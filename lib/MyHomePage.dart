import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});
  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage>{
  //-----------------------------------------------
  final _search_cont = TextEditingController(text: 'Dhaka');

  bool _loading = false;
  String? _error;
  String? _resolvedCity;

  ///for current value
  double? _temC;
  double? _windkph;
  int? _wCode;
  String? _wText;

  double ? _hei, _low;

  List<_Hourly> _hourly = [];
  List<_Daily> _daily = [];




  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    _fetch_Weather('Dhaka');
  }

  Future<({String? city, double? lat, double? lon})> _geoLocation(String city) async {
    try {
      final url =
          'https://geocoding-api.open-meteo.com/v1/search?name=$city&count=1&format=json';
      final response = await http.get(Uri.parse(url));
      final deData = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode != 200) throw Exception('Response Code ${response.statusCode}');

      final result = (deData['results'] as List?) ?? [];
      if (result.isEmpty) throw Exception('City not found');
      final m = result.first as Map<String, dynamic>;

      final lat = (m['latitude'] as num).toDouble();
      final long = (m['longitude'] as num).toDouble();
      final name = "${m['name']}, ${m['country']}.";

      //print('Lat: $lat, Long: $long, $name');
      return (city: name, lat: lat, lon: long);

    } catch (e) {
      throw Exception(e.toString());
    }
  }



  Future<void> _fetch_Weather(String city) async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final getGeoData = await _geoLocation(city);


      //https://api.open-meteo.com/v1/forecast?latitude=52.52&longitude=13.41&daily=temperature_2m_max,temperature_2m_min,sunrise,sunset&hourly=temperature_2m,weather_code,wind_speed_10m&current=temperature_2m,weather_code,wind_speed_10m&timezone=auto

      final url = 'https://api.open-meteo.com/v1/forecast'
          '?latitude=${getGeoData.lat}&longitude=${getGeoData.lon}'
          '&daily=temperature_2m_max,temperature_2m_min,'
          'sunrise,sunset&hourly=temperature_2m,'
          'weather_code,wind_speed_10m&current=temperature_2m,'
          'weather_code,wind_speed_10m'
          '&timezone=auto';
      final response = await http.get(Uri.parse(url));
      print('Weather Data: ${response.body}');

      if(response.statusCode !=200) throw Exception('Response: ${response.statusCode}');
      final deData = jsonDecode(response.body) as Map<String , dynamic>;

      ///TODO current Data
      final current = deData['current']  as Map<String, dynamic>;
      final temp = (current['temperature_2m'] as num).toDouble();
      final wCode = (current['weather_code'] as num).toInt();
      final wSpeed = (current['wind_speed_10m'] as num).toDouble();
      final wText = current['wind_speed_10m'].toString();

      ///TODO ourly Data
      final hourly = deData['hourly'] as Map<String, dynamic>;
      final hTime = List<String>.from(hourly['time'] as List);
      final hTemp = List<num>.from(hourly['temperature_2m'] as List);
      final hwCode = List<num>.from(hourly['weather_code'] as List);

      final outHourly = <_Hourly>[];
      for(var i=0; i < hTime.length; i++ ){
        outHourly.add(_Hourly(
            DateTime.parse(hTime[i]),
            (hTemp[i]).toDouble(),
            (hwCode[i]).toInt()
        ));
      }

      setState(() {
        _resolvedCity = getGeoData.city;
        _temC = temp;
        _wCode = wCode;
        _wText = wText;
        _windkph = wSpeed;
        _hourly = outHourly;
        _loading = false;
      });

    }
    catch (e) {
      throw Exception(e.toString());
    } finally {
      setState(() {});
    }
  }




  String _codeTotxta( int? c ){
    if( c == null ) return "_";
    if( c == 0 ) return "Clear Sky";
    if([1,2,3].contains(c)) return "Mainly clear";
    if([45, 48].contains(c)) return "Fog";
    if([51,53,55,56,57].contains(c)) return "Drizzle";
    if([61,63,65,66,67].contains(c)) return "Rain";
    if([71,73,75,77].contains(c)) return "Snow";
    if([80,81,82].contains(c)) return "Rain showers";
    if([85,86].contains(c)) return "Show Shower";
    if(c==95) return "Thunderstorm";
    if(c==96) return "Hail";
    return 'Cloudy';
  }

  IconData _codeToicon( int? c ){
    if( c == 0 ) return Icons.foggy;
    if([1,2,3].contains(c)) return Icons.close_outlined;
    if([45, 48].contains(c)) return Icons.foggy;
    if([51,53,55,56,57].contains(c)) return Icons.grain_sharp;
    if([61,63,65,66,67].contains(c)) return Icons.water_drop;
    if([71,73,75,77].contains(c)) return Icons.ac_unit;
    if([80,81,82].contains(c)) return Icons.deblur_rounded;
    if([85,86].contains(c)) return Icons.snowing;
    if(c==95) return Icons.thunderstorm;
    if(c==96) return Icons.thunderstorm;
    return Icons.cloud;
  }

  //-----------------------------------------------
  @override
  Widget build(BuildContext context) {
    final tStylw = Theme.of(context).textTheme;
    return Scaffold(
      //================================

      appBar: AppBar(
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        centerTitle: true,
        title: Text(
          'Weather App',
          style: tStylw.titleLarge?.copyWith(color: Colors.white),
        ),
      ),


      body: RefreshIndicator(
        onRefresh: ()=> _fetch_Weather(_search_cont.text),
        child: Container(
          padding: EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF962AB2),
                Color(0xCC4687FD),
              ]
            )
          ),
          child: ListView(
            children: [

              Row(
                children: [
                  Expanded(child: TextField(
                    controller: _search_cont,
                    decoration: InputDecoration(
                      hintText: 'Search',
                      hintStyle: TextStyle(color: Colors.black, fontSize: 20),
                      contentPadding: EdgeInsets.symmetric(horizontal: 20),
                      filled: true,
                      fillColor: Colors.white,
                      enabledBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: Colors.black),
                        borderRadius: BorderRadius.all(Radius.circular(10)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: Colors.red),
                        borderRadius: BorderRadius.all(Radius.circular(10)),
                      ),
                    ),
                  )),
                  SizedBox(width: 10),
                  FilledButton(onPressed: _loading? null : ()=> _fetch_Weather(_search_cont.text), child: Text('Go', style: TextStyle(color: Colors.white, fontSize: 17))),
                ],
              ),

              const SizedBox(height: 16),
              if(_loading) const LinearProgressIndicator(),
              if(_error !=null) Text(_error!, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              SizedBox(height: 8),

              Column(
                children: [
                  Text('My Location', style: TextStyle(fontSize: 16, fontWeight: FontWeight.normal, color: Colors.white)),
                  Text(_resolvedCity ?? 'Bangladesh', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
                ],
              ),

              SizedBox(height: 8),
              if(_temC !=null )...[
                Center(child: Text( "${_temC!.toStringAsFixed(0)}°C", style: TextStyle(fontSize: 99, color: Colors.white, fontWeight: FontWeight.bold)))
              ],


              if(_windkph !=null ) Card(
                elevation: 0,
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('Sunny conditions likely through today. Wind up to $_windkph km/h.'),
                ),
              ),


              const SizedBox(height: 8),
              if(_hourly.isNotEmpty)
                Card(
                  child: SizedBox(
                    height: 75,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _hourly.length,
                      itemBuilder: (_,__) => const SizedBox(width: 12),
                      separatorBuilder: (_,i){
                        final h = _hourly[i];
                        final label = i == 0? 'Now': h.time.hour.toString();
                        return Column(
                          children: [
                            Text(label),
                            Icon(_codeToicon(h.code)),
                            Text("${h.temp.toStringAsFixed(0)}°C"),
                          ],
                        );
                      },
                    ),
                  ),
                ),



            ],
          ),
        ),
      ),

      //================================
    );
  }
}





class _Hourly {
  final DateTime time;
  final double temp;
  final int code;

  _Hourly(this.time, this.temp, this.code);
}

class _Daily {
  final DateTime date;
  final double tMin, tMax;

  _Daily(this.date, this.tMin, this.tMax);
}
