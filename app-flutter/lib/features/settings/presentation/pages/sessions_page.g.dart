// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sessions_page.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(phoneSessions)
final phoneSessionsProvider = PhoneSessionsProvider._();

final class PhoneSessionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<PhoneSession>>,
          List<PhoneSession>,
          FutureOr<List<PhoneSession>>
        >
    with
        $FutureModifier<List<PhoneSession>>,
        $FutureProvider<List<PhoneSession>> {
  PhoneSessionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'phoneSessionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$phoneSessionsHash();

  @$internal
  @override
  $FutureProviderElement<List<PhoneSession>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<PhoneSession>> create(Ref ref) {
    return phoneSessions(ref);
  }
}

String _$phoneSessionsHash() => r'87c9e25dd27c56fd00853a50a26f581d5f61a42e';
