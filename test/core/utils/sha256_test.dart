import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/core/utils/sha256.dart';

void main() {
  // Expected values from Python's hashlib. The lengths around 55/56/64 cross
  // the padding and block boundaries.
  final cases = {
    'empty': (
      '',
      'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
    ),
    'abc': (
      'abc',
      'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
    ),
    '55 bytes': (
      'a' * 55,
      '9f4390f8d30c2dd92ec9f095b65e2b9ae9b0a925a5258e241c9f1e910f734318',
    ),
    '56 bytes': (
      'a' * 56,
      'b35439a4ac6f0948b6d6f9e3c6af0f5f590ce20f1bde7090ef7970686ec6738a',
    ),
    '64 bytes': (
      'a' * 64,
      'ffe054fe7ae0cb6dc65c3af9b61d5209f439851db43d0ba5997337df154668eb',
    ),
    '1000 bytes': (
      'a' * 1000,
      '41edece42d63e8d9bf515a9ba6932e1c20cbc9f5a5d134645adb5db1b9737ea3',
    ),
    'non-ASCII': (
      'héllo ✓',
      '5657cdef8a85a584e0e961e6f8247cf5d3f8ed21496ed6fdbcfd43a761e94245',
    ),
  };

  for (final MapEntry(key: name, value: (input, expected)) in cases.entries) {
    test('hashes $name', () => expect(sha256Hex(input), expected));
  }
}
