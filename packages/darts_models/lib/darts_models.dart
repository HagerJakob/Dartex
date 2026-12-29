/// Full serialized state, ordered within a display session.
typedef Snapshot = ({String sessionId, int revision, String payload});

/// Transient effects are never used to reconstruct state.
typedef Cue = ({String sessionId, int revision, String id, String kind});
typedef Pairing = ({String sessionId, String code, DateTime expiresUtc});
