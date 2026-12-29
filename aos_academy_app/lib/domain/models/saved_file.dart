// AOS26: a file the app saved on this phone (AD-32).

/// [uri] opens it again. [inDownloads] is false when the academy chose the
/// place itself, which Android 9 and older ask for.
typedef SavedFile = ({Uri uri, bool inDownloads});
