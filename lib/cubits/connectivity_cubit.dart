import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
class ConnectivityCubit extends Cubit<bool>{StreamSubscription<List<ConnectivityResult>>? _sub;ConnectivityCubit():super(true){_check();_sub=Connectivity().onConnectivityChanged.listen((r)=>emit(r.any((e)=>e!=ConnectivityResult.none)));}Future<void> _check()async{final r=await Connectivity().checkConnectivity();emit(r.any((e)=>e!=ConnectivityResult.none));}@override Future<void> close(){_sub?.cancel();return super.close();}}
