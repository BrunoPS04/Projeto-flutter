
// TELA INICIAL: barra de navegação com 3 abas (Plantas, Espécies, Ambientes).
// Ao voltar para Plantas, recarrega a lista (nomes de espécie/ambiente podem ter mudado).


import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cubits/planta_cubit.dart';
import 'ambiente_list_page.dart';
import 'especie_list_page.dart';
import 'planta_list_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _indice = 0;

  static const _paginas = <Widget>[
    PlantaListPage(),
    EspecieListPage(),
    AmbienteListPage(),
  ];

  void _trocarAba(int i) {
    setState(() => _indice = i);
    // Ao voltar para as plantas, atualiza os nomes de espécie e ambiente
    // (podem ter sido editados nas outras abas).
    if (i == 0) context.read<PlantaCubit>().recarregar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _indice, children: _paginas),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indice,
        onDestinationSelected: _trocarAba,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.local_florist_outlined),
            selectedIcon: Icon(Icons.local_florist),
            label: 'Plantas',
          ),
          NavigationDestination(
            icon: Icon(Icons.eco_outlined),
            selectedIcon: Icon(Icons.eco),
            label: 'Espécies',
          ),
          NavigationDestination(
            icon: Icon(Icons.wb_sunny_outlined),
            selectedIcon: Icon(Icons.wb_sunny),
            label: 'Ambientes',
          ),
        ],
      ),
    );
  }
}
