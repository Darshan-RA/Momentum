enum BrowserFeature {
  voluntaryBrowserFree,
  wholeAppShielding,
  privateTabDetection,
  domainFiltering,
}

enum Availability { available, notYet, notOffered }

/// What Momentum can honestly do about browsers in this version.
/// Update this table (and docs/protection-feasibility.md) only with test evidence.
class BrowserProtectionReport {
  BrowserProtectionReport._();

  static const Map<BrowserFeature, Availability> current = {
    BrowserFeature.voluntaryBrowserFree: Availability.available,
    BrowserFeature.wholeAppShielding: Availability.notYet,
    BrowserFeature.privateTabDetection: Availability.notOffered,
    BrowserFeature.domainFiltering: Availability.notOffered,
  };

  static String title(BrowserFeature f) {
    switch (f) {
      case BrowserFeature.voluntaryBrowserFree:
        return 'Browser-free pledge';
      case BrowserFeature.wholeAppShielding:
        return 'Shield selected apps';
      case BrowserFeature.privateTabDetection:
        return 'Private / incognito tab detection';
      case BrowserFeature.domainFiltering:
        return 'Website filtering';
    }
  }

  static String explanation(BrowserFeature f) {
    switch (f) {
      case BrowserFeature.voluntaryBrowserFree:
        return 'A promise you make to yourself. Momentum reminds you of it but does not enforce it.';
      case BrowserFeature.wholeAppShielding:
        return 'Needs special Android permissions and a policy review before it can be offered.';
      case BrowserFeature.privateTabDetection:
        return 'Not possible to do reliably and privately, so Momentum does not claim it.';
      case BrowserFeature.domainFiltering:
        return 'Not reliable as private-mode detection, so it is not offered.';
    }
  }

  static String label(Availability a) {
    switch (a) {
      case Availability.available:
        return 'Available';
      case Availability.notYet:
        return 'Not available yet';
      case Availability.notOffered:
        return 'Not offered';
    }
  }
}
