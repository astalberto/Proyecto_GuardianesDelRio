/// Qué se vio (DATA_MODEL.md, Report.category).
enum ReportCategory {
  trash('trash', 'Basura'),
  sewage('sewage', 'Aguas sucias'),
  debris('debris', 'Escombros'),
  smell('smell', 'Mal olor'),
  flood('flood', 'Inundación'),
  landslide('landslide', 'Deslave');

  const ReportCategory(this.id, this.label);

  final String id;
  final String label;

  static ReportCategory fromId(String id) => values.firstWhere(
    (category) => category.id == id,
    orElse: () => throw ArgumentError.value(id, 'id', 'Categoría desconocida'),
  );
}
