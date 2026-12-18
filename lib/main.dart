import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'services/api_service.dart';
import 'services/local_database.dart';
import 'cubits/auth_cubit.dart';import 'cubits/book_cubit.dart';import 'cubits/loan_cubit.dart';import 'cubits/theme_cubit.dart';import 'cubits/connectivity_cubit.dart';
import 'pages/auth_gate.dart';
import 'cubits/auth_state.dart';
Future<void> main()async{WidgetsFlutterBinding.ensureInitialized();if(kIsWeb)databaseFactory=databaseFactoryFfiWeb;await LocalDatabase.instance.database;final api=ApiService();runApp(MultiBlocProvider(providers:[BlocProvider(create:(_)=>AuthCubit(api)..checkSession()),BlocProvider(create:(_)=>BookCubit(api)..fetchBooks()),BlocProvider(create:(_)=>LoanCubit(api)),BlocProvider(create:(_)=>ThemeCubit()..load()),BlocProvider(create:(_)=>ConnectivityCubit())],child:MultiBlocListener(listeners:[BlocListener<AuthCubit,AuthState>(listenWhen:(a,b)=>b is AuthAuthenticated,listener:(context,state)=>context.read<LoanCubit>().fetchLoans()),BlocListener<ConnectivityCubit,bool>(listenWhen:(a,b)=>!a&&b,listener:(context,online){context.read<BookCubit>().fetchBooks();if(context.read<AuthCubit>().state is AuthAuthenticated){context.read<LoanCubit>().fetchLoans();}})],child:const MyApp())));}
class MyApp extends StatelessWidget{const MyApp({super.key});@override Widget build(BuildContext context)=>BlocBuilder<ThemeCubit,ThemeMode>(builder:(context,mode)=>MaterialApp(title:'SiPustaka',debugShowCheckedModeBanner:false,theme:ThemeData(colorScheme:ColorScheme.fromSeed(seedColor:const Color(0xFF1565C0)),useMaterial3:true,scaffoldBackgroundColor:const Color(0xFFF5F7FA)),darkTheme:ThemeData(colorScheme:ColorScheme.fromSeed(seedColor:const Color(0xFF1565C0),brightness:Brightness.dark),useMaterial3:true),themeMode:mode,home:const AuthGate()));}
