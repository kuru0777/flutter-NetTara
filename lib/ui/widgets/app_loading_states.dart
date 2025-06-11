import 'package:flutter/material.dart';

class AppLoadingStates {
  // Loading State
  static const Widget loading = MaterialApp(
    home: Scaffold(body: Center(child: CircularProgressIndicator())),
    debugShowCheckedModeBanner: false,
  );

  // Settings Loading State
  static const Widget settingsLoading = MaterialApp(
    home: Scaffold(body: Center(child: CircularProgressIndicator())),
    debugShowCheckedModeBanner: false,
  );

  // Theme Error State
  static Widget themeError(Object error) {
    return MaterialApp(
      home: Scaffold(body: Center(child: Text('Tema yüklenemedi: $error'))),
      debugShowCheckedModeBanner: false,
    );
  }

  // App Error State
  static Widget appError(Object error) {
    return MaterialApp(
      home: Scaffold(
        body: Center(child: Text('Uygulama başlatılamadı: $error')),
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}
