/// A file the customer picked as a reference for a custom job request.
/// [type] is `image`, `video` or `document`.
class RequestAttachment {
  RequestAttachment({
    required this.path,
    required this.name,
    required this.type,
  });

  final String path;
  final String name;
  final String type;
}

/// Holds the files picked in [RequestAttachmentsCard] so the form screen can
/// read them when it submits.
class RequestAttachmentsController {
  final List<RequestAttachment> files = [];

  List<String> get paths => files.map((final f) => f.path).toList();
}
