class CustomField {
  final String id;
  final String label;
  final String value;
  final bool isSensitive;

  const CustomField({
    required this.id,
    required this.label,
    required this.value,
    this.isSensitive = false,
  });

  CustomField copyWith({
    String? id,
    String? label,
    String? value,
    bool? isSensitive,
  }) {
    return CustomField(
      id: id ?? this.id,
      label: label ?? this.label,
      value: value ?? this.value,
      isSensitive: isSensitive ?? this.isSensitive,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'label': label,
        'value': value,
        'isSensitive': isSensitive,
      };

  factory CustomField.fromJson(Map<String, dynamic> json) {
    return CustomField(
      id: json['id'] as String? ?? '',
      label: json['label'] as String? ?? '',
      value: json['value'] as String? ?? '',
      isSensitive: json['isSensitive'] as bool? ?? false,
    );
  }
}
