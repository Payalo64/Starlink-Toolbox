/// Keep independent error states for preferences and report history.
class PersistenceStatus {
  bool preferencesFailed = false;
  bool historyFailed = false;
  int pendingHistory = 0;
  bool get historyPending => pendingHistory > 0;

  void begin({required bool rows}) {
    if (rows) pendingHistory++;
  }

  void finish({bool? preferencesOk, bool? rowsOk}) {
    if (preferencesOk != null) preferencesFailed = !preferencesOk;
    if (rowsOk != null) {
      historyFailed = !rowsOk;
      if (pendingHistory > 0) pendingHistory--;
    }
  }
}
