import 'package:vrlizate_cast/vrlizate_cast.dart';

/// Minimal example defining PIN-protected spectator access for a cast session.
VrCastAccessPolicy buildProtectedPolicy() {
  return VrCastAccessPolicy(pinCode: '4829', maxViewers: 2);
}

void main() {
  final policy = buildProtectedPolicy();
  assert(policy.requiresPin && policy.maxViewers == 2);
}
