import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'login.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    
    _controller = AnimationController(vsync: this);
    Future.delayed(const Duration(seconds: 9), () {
     
      if (!mounted) return;
      Navigator.pushReplacement(
      
        context,
        MaterialPageRoute(
          builder: (_) => const LoginPage(),
        ), 
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Lottie.network(
          'https://lottie.host/95c19c9a-a193-4875-8da9-3986e869cf94/vbagAVgnEr.json',
          controller: _controller,
          repeat: true,
          height: 300,
          width: 300,
          onLoaded: (composition) {
            _controller.duration = composition.duration;
            _controller.repeat(); 
          },
        ),
      ),
    );
  }
}