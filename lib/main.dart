
// 1. Inicializa o Supabase (backend remoto) e abre o SQLite (banco local).
// 2. Registra os Cubits no topo da árvore (MultiBlocProvider): Espécie, Ambiente, Planta e Sync.
// 3. Abre a HomePage em português (pt-BR).
// O banco local é a fonte principal dos dados; o Supabase só é acessado pelo SyncService.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/env.dart';
import 'cubits/ambiente_cubit.dart';
import 'cubits/especie_cubit.dart';
import 'cubits/planta_cubit.dart';
import 'cubits/sync_cubit.dart';
import 'data/local/database_helper.dart';
import 'data/repositories/ambiente_repository.dart';
import 'data/repositories/especie_repository.dart';
import 'data/repositories/planta_repository.dart';
import 'data/sync/sync_service.dart';
import 'ui/pages/home_page.dart';

Future<void> main() async {
  // Necessário antes de usar plugins (Supabase, SQLite) antes do runApp.
  WidgetsFlutterBinding.ensureInitialized();

  // Configura o cliente do Supabase (URL + chave publishable do env.dart).
  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabasePublishableKey,
  );

  // Abre (e cria, na primeira vez) o banco local antes de mostrar as telas.
  await DatabaseHelper.instance.database;

  runApp(const MeuJardimApp());
}

class MeuJardimApp extends StatelessWidget {
  const MeuJardimApp({super.key});

  @override
  Widget build(BuildContext context) {
    final helper = DatabaseHelper.instance;
    // Os Cubits são criados UMA vez aqui, no topo da árvore, e ficam disponíveis
    // para todas as telas (context.read / BlocBuilder).
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          // Cada Cubit recebe o seu repositório (que fala com o SQLite).
          // '..carregar()' já busca a lista assim que o Cubit é criado.
          create: (_) => EspecieCubit(EspecieRepository(helper))..carregar(),
        ),
        BlocProvider(
          create: (_) => AmbienteCubit(AmbienteRepository(helper))..carregar(),
        ),
        BlocProvider(
          create: (_) => PlantaCubit(PlantaRepository(helper))..carregar(),
        ),
        BlocProvider(
          // SyncCubit.iniciar(): passa a ouvir alterações e a conexão, e faz a 1ª sincronização.
          create: (_) => SyncCubit(SyncService(helper))..iniciar(),
        ),
      ],
      child: MaterialApp(
        title: 'Meu Jardim',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: Colors.green, useMaterial3: true),
        // Textos do sistema (calendário, botões) em português.
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const HomePage(),
      ),
    );
  }
}
