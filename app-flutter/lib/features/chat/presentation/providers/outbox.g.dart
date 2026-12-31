// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'outbox.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Messages that the server does not have yet, oldest first. They are saved on the phone
/// and go out one after the other, so they arrive in the order they were written. The id
/// of a message never changes, so a lost answer cannot send it twice.

@ProviderFor(Outbox)
final outboxProvider = OutboxProvider._();

/// Messages that the server does not have yet, oldest first. They are saved on the phone
/// and go out one after the other, so they arrive in the order they were written. The id
/// of a message never changes, so a lost answer cannot send it twice.
final class OutboxProvider extends $NotifierProvider<Outbox, List<OutMessage>> {
  /// Messages that the server does not have yet, oldest first. They are saved on the phone
  /// and go out one after the other, so they arrive in the order they were written. The id
  /// of a message never changes, so a lost answer cannot send it twice.
  OutboxProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'outboxProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$outboxHash();

  @$internal
  @override
  Outbox create() => Outbox();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<OutMessage> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<OutMessage>>(value),
    );
  }
}

String _$outboxHash() => r'14a2c515b0dc2f178b5e1d2cc464e3390ba79f46';

/// Messages that the server does not have yet, oldest first. They are saved on the phone
/// and go out one after the other, so they arrive in the order they were written. The id
/// of a message never changes, so a lost answer cannot send it twice.

abstract class _$Outbox extends $Notifier<List<OutMessage>> {
  List<OutMessage> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<OutMessage>, List<OutMessage>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<OutMessage>, List<OutMessage>>,
              List<OutMessage>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The last message that was delivered. An open chat takes it from here, in case the
/// event of the server comes later than the answer.

@ProviderFor(SentMessages)
final sentMessagesProvider = SentMessagesProvider._();

/// The last message that was delivered. An open chat takes it from here, in case the
/// event of the server comes later than the answer.
final class SentMessagesProvider
    extends $NotifierProvider<SentMessages, SentMessage?> {
  /// The last message that was delivered. An open chat takes it from here, in case the
  /// event of the server comes later than the answer.
  SentMessagesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sentMessagesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sentMessagesHash();

  @$internal
  @override
  SentMessages create() => SentMessages();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SentMessage? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SentMessage?>(value),
    );
  }
}

String _$sentMessagesHash() => r'587ff86a8e775ec07e18778af007e8f06545473e';

/// The last message that was delivered. An open chat takes it from here, in case the
/// event of the server comes later than the answer.

abstract class _$SentMessages extends $Notifier<SentMessage?> {
  SentMessage? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SentMessage?, SentMessage?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SentMessage?, SentMessage?>,
              SentMessage?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
