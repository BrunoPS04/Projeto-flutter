
// RECURSO NATIVO: CÂMERA (image_picker).
// tirarFoto(): abre a câmera, copia o arquivo para documentos/fotos (a pasta temporária
// pode ser limpa pelo Android) e devolve o caminho. apagar(): remove arquivos de foto.

import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// Tira fotos com a câmera e guarda os arquivos na pasta do aplicativo.
class FotoService {
  FotoService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// Abre a câmera. Devolve o caminho da foto já copiada para a pasta
  /// permanente do app, ou `null` se o usuário cancelou.
  ///
  /// O arquivo devolvido pelo `image_picker` fica numa pasta temporária que
  /// o Android pode limpar; por isso a foto é copiada para `documentos/fotos`.
  Future<String?> tirarFoto() async {
    // 1) Abre a câmera nativa do Android (recurso nativo). Devolve null se o usuário cancelar.
    final foto = await _picker.pickImage(
      source: ImageSource.camera,
      // Compressão: arquivo menor, upload mais rápido.
      imageQuality: 75,
      // Limita a largura da imagem, em pixels.
      maxWidth: 1280,
    );
    if (foto == null) return null;

    // 2) O arquivo da câmera fica numa pasta TEMPORÁRIA (o Android pode apagar).
    // Por isso copiamos para a pasta do próprio app.
    final pasta = await _pastaFotos();
    final destino = p.join(pasta.path, '${const Uuid().v4()}.jpg');
    // Nome único (UUID), para nunca sobrescrever outra foto.
    await File(foto.path).copy(destino);
    // Este caminho é salvo no SQLite (plantas.foto_path).
    return destino;
  }

  /// Apaga um arquivo de foto, ignorando erros (já apagado, sem permissão...).
  Future<void> apagar(String? caminho) async {
    if (caminho == null) return;
    try {
      final arquivo = File(caminho);
      if (await arquivo.exists()) await arquivo.delete();
    } catch (_) {
      // Limpeza é "melhor esforço": um arquivo sobrando não quebra o app.
    }
  }

  Future<Directory> _pastaFotos() async {
    // Pasta privada do app: só ele acessa e é apagada se desinstalar.
    final base = await getApplicationDocumentsDirectory();
    final pasta = Directory(p.join(base.path, 'fotos'));
    if (!await pasta.exists()) await pasta.create(recursive: true);
    return pasta;
  }
}
