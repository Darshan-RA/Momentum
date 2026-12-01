enum FeelingState { ready, okay, tired, stressed }

extension FeelingLabel on FeelingState {
  String get label {
    switch (this) {
      case FeelingState.ready:
        return 'Ready';
      case FeelingState.okay:
        return 'Okay';
      case FeelingState.tired:
        return 'Tired';
      case FeelingState.stressed:
        return 'Stressed';
    }
  }
}

/// Everything is optional and user-chosen. Nothing here is stored or synced.
class SessionContext {
  const SessionContext({this.feeling, this.recentEarlyEnds = 0});

  final FeelingState? feeling;

  /// Number of the last three sessions that were ended early.
  final int recentEarlyEnds;
}
