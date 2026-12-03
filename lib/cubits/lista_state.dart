
// ESTADO das telas de lista: carregando, sucesso, vazio ou erro (status + itens + mensagem).
// A tela escolhe o que desenhar a partir do status (ver ListaEstadoView).


// ignore_for_file: prefer_const_constructors_in_immutables

import 'package:equatable/equatable.dart';

/// Os quatro estados que as telas de lista tratam.
enum ListaStatus { carregando, sucesso, vazio, erro }

class ListaState<T> extends Equatable {
  const ListaState._(this.status, this.itens, this.mensagem);

  // Um construtor nomeado para cada situação que a tela precisa tratar:
  ListaState.carregando() : this._(ListaStatus.carregando, <T>[], null);
  ListaState.vazio() : this._(ListaStatus.vazio, <T>[], null);
  ListaState.sucesso(List<T> itens) : this._(ListaStatus.sucesso, itens, null);
  ListaState.erro(String mensagem) : this._(ListaStatus.erro, <T>[], mensagem);

  // status: qual dos 4 estados a tela deve desenhar.
  final ListaStatus status;
  // itens: só vem preenchido no estado 'sucesso'.
  final List<T> itens;
  // mensagem: texto do erro, só no estado 'erro'.
  final String? mensagem;

  // Equatable: o Cubit só emite (e a tela só redesenha) quando o estado realmente mudou.
  @override
  List<Object?> get props => [status, itens, mensagem];
}
