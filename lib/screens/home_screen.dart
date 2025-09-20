import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:halal_app/core/config.dart';
import 'package:halal_app/models/surahs.dart';
import 'package:halal_app/screens/surahs_details_screen.dart';
import 'package:halal_app/widgets/quran_tile.dart';
import 'dart:developer';
import 'package:http/http.dart' as http;

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  static const String routeName = '/';

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<Surahs>> data;

  Future<List<Surahs>> _fetchChapters() async {
    try {
      final response = await http.get(
        Uri.parse('${Config.baseApiUrl}/surah.json'),
      );

      if (response.statusCode == 200) {
        final List<dynamic> json = jsonDecode(response.body);
        final List<Surahs> chapters = json
            .map((e) => Surahs.fromJson(e))
            .toList();

        return chapters;
      } else {
        throw Exception('Failed to load chapters');
      }
    } catch (e) {
      log(e.toString());
      throw Exception('Failed to load chapters');
    }
  }

  @override
  void initState() {
    super.initState();
    data = _fetchChapters();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            Future.delayed(const Duration(seconds: 1));
            () {
              setState(() {
                data = _fetchChapters();
              });
            };
          },
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text('Quran App', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 20),
              FutureBuilder<List<Surahs>>(
                future: data,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  } else if (snapshot.hasError) {
                    //error
                    return Center(child: Text(snapshot.error.toString()));
                  } else if (snapshot.hasData) {
                    //success
                    return ListView.separated(
                      separatorBuilder: (context, index) {
                        return const Divider();
                      },
                      shrinkWrap: true,
                      physics: NeverScrollableScrollPhysics(),
                      itemCount: snapshot.data!.length,
                      itemBuilder: (context, index) {
                        final Surahs surahs = snapshot.data![index];
                        return QuranTile(
                          onTap: () {
                            Navigator.of(context).pushNamed(
                              SurahDetailsScreen.routeName,
                              arguments: index + 1,
                            );
                          },
                          verseNumber: index + 1,
                          surahName: surahs.surahName!,
                          revelationPlace: surahs.revelationPlace!,
                          totalAyah: surahs.totalAyah!,
                          surahNameArabic: surahs.surahNameArabic!,
                        );
                      },
                    );
                  } else {
                    return const Center(child: Text('No Data'));
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
