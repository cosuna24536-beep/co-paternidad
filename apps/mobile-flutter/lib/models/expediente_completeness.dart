/// Documentos esenciales del expediente. Denominador EXPLICITO y fijo (no se
/// inventan documentos): acta de nacimiento y poliza de seguro por hijo/a, y
/// el convenio legal de la familia (cuenta para todos los hijos). Pasaporte y
/// "otro registro" son opcionales y no entran en el conteo.
class EssentialDoc {
  final String type;
  final String label;
  final bool perChild;
  const EssentialDoc(this.type, this.label, {required this.perChild});
}

const List<EssentialDoc> kEssentialDocs = [
  EssentialDoc('acta_nacimiento', 'Acta de nacimiento', perChild: true),
  EssentialDoc('seguro', 'Póliza de seguro', perChild: true),
  EssentialDoc('convenio', 'Convenio legal', perChild: false),
];

class ChildCompleteness {
  final String childId;
  final String childName;
  final int have;
  final int total;
  final List<EssentialDoc> missing;
  const ChildCompleteness({
    required this.childId,
    required this.childName,
    required this.have,
    required this.total,
    required this.missing,
  });
  bool get complete => missing.isEmpty;
  String get label => 'Documentos $have de $total';
}

String _norm(Object? v) => (v ?? '').toString().trim().toLowerCase();

/// [documents] = items de `GET /legal` (doc_type, child_name). Un documento
/// sin hijo asignado cuenta para el hijo unico si la familia tiene uno solo;
/// con varios hijos no se adivina.
List<ChildCompleteness> expedienteCompleteness({
  required List<Map<String, dynamic>> children,
  required List<dynamic> documents,
}) {
  final docs = documents.whereType<Map>().toList();
  bool has(EssentialDoc e, Map<String, dynamic> child) {
    final name = _norm(child['displayName'] ?? child['name']);
    return docs.any((d) {
      if (_norm(d['doc_type'] ?? d['docType']) != e.type) return false;
      if (!e.perChild) return true;
      final dn = _norm(d['child_name'] ?? d['childName']);
      if (dn.isEmpty) return children.length == 1;
      return dn == name;
    });
  }

  return [
    for (final c in children)
      () {
        final missing = [
          for (final e in kEssentialDocs)
            if (!has(e, c)) e,
        ];
        return ChildCompleteness(
          childId: (c['id'] ?? '').toString(),
          childName: (c['displayName'] ?? c['name'] ?? 'Hijo/a').toString(),
          have: kEssentialDocs.length - missing.length,
          total: kEssentialDocs.length,
          missing: missing,
        );
      }(),
  ];
}
