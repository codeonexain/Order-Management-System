import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';

class ConnectivityService extends GetxService {
  final RxBool isConnected = true.obs;
  late StreamSubscription<ConnectivityResult> _connectivitySubscription;

  @override
  void onInit() {
    super.onInit();
    
    _initConnectivity();
  }

  Future<void> _initConnectivity() async {
    try {
      final connectivityResult = await Connectivity().checkConnectivity();
      isConnected.value = connectivityResult != ConnectivityResult.none;
      
      
      _connectivitySubscription = Connectivity().onConnectivityChanged.listen((ConnectivityResult result) {
        isConnected.value = result != ConnectivityResult.none;
      });
    } catch (e) {
      isConnected.value = false;
    }
  }

  @override
  void onClose() {
    _connectivitySubscription.cancel();
    super.onClose();
  }
} 