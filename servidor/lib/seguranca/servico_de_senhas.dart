// =============================================================================
// servico_de_senhas.dart
// Transforma senhas em hash (bcrypt) e confere senhas digitadas no login.
// A senha em texto puro nunca é gravada no banco.
// =============================================================================

import 'dart:isolate';

import 'package:bcrypt/bcrypt.dart';

/// Custo do bcrypt: quanto maior, mais lento (e mais difícil de quebrar).
/// 10 é o mesmo custo usado pelo SQL que cria o administrador padrão.
const _custoDoHash = 10;

/// Gera o hash bcrypt de uma senha.
/// Roda em outra thread (Isolate) para não travar a API enquanto calcula.
Future<String> gerarHashDaSenha(String senha) =>
    Isolate.run(() => BCrypt.hashpw(senha, BCrypt.gensalt(logRounds: _custoDoHash)));

/// Confere se a [senha] digitada corresponde ao [hash] gravado.
Future<bool> conferirSenha(String senha, String hash) => Isolate.run(() {
  try {
    return BCrypt.checkpw(senha, hash);
  } catch (_) {
    // Hash corrompido ou em formato desconhecido: trata como senha errada.
    return false;
  }
});
