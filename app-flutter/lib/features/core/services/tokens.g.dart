// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tokens.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(tokens)
final tokensProvider = TokensProvider._();

final class TokensProvider extends $FunctionalProvider<Tokens, Tokens, Tokens>
    with $Provider<Tokens> {
  TokensProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tokensProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tokensHash();

  @$internal
  @override
  $ProviderElement<Tokens> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Tokens create(Ref ref) {
    return tokens(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Tokens value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Tokens>(value),
    );
  }
}

String _$tokensHash() => r'ed06ada2694d6e11966b960bff4ac6c642b5ea34';
