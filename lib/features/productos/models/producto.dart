import 'package:hive/hive.dart';

part 'producto.g.dart';

// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// 📦 NIVEL DE VENTA
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
@HiveType(typeId: 1)
class NivelVenta {
  @HiveField(0)
  String nombre; // "Unidad", "Paquete", "Caja", "Arroba", "Saco"

  @HiveField(1)
  double cantidadBase; // cuántas unidades base contiene este nivel

  @HiveField(2)
  double precioVenta; // calculado automáticamente

  @HiveField(3)
  double margen;

  NivelVenta({
    required this.nombre,
    required this.cantidadBase,
    required this.precioVenta,
    required this.margen,
  });
}

class NivelVentaAdapter extends TypeAdapter<NivelVenta> {
  @override
  final int typeId = 1;

  @override
  NivelVenta read(BinaryReader reader) {
    final n = reader.readByte();
    final f = <int, dynamic>{
      for (int i = 0; i < n; i++) reader.readByte(): reader.read(),
    };
    return NivelVenta(
      nombre: f[0] as String,
      cantidadBase: f[1] as double,
      precioVenta: f[2] as double,
      margen: f[3] as double,
    );
  }

  @override
  void write(BinaryWriter writer, NivelVenta obj) {
    writer
      ..writeByte(4)
      ..writeByte(0)
      ..write(obj.nombre)
      ..writeByte(1)
      ..write(obj.cantidadBase)
      ..writeByte(2)
      ..write(obj.precioVenta)
      ..writeByte(3)
      ..write(obj.margen);
  }

  @override
  int get hashCode => typeId.hashCode;
  @override
  bool operator ==(Object o) =>
      identical(this, o) || (o is NivelVentaAdapter && typeId == o.typeId);
}

// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// 🛒 PRODUCTO
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
@HiveType(typeId: 0)
class Producto extends HiveObject {
  @HiveField(0)
  String categoria;

  @HiveField(1)
  String marca;

  @HiveField(2)
  String presentacion;

  @HiveField(3)
  double precioCompraUnidad; // precio por UNIDAD BASE (calculado al ingresar)

  @HiveField(4)
  double stock; // siempre en unidades base

  @HiveField(5)
  String imagen;

  @HiveField(6)
  String imagenUrl;

  @HiveField(7)
  List<int>? imagenBytes;

  @HiveField(8)
  List<NivelVenta> niveles;

  @HiveField(9)
  String tipoEstructura; // "simple" | "paquete" | "caja" | "peso"

  // ── Info de compra (para mostrar al admin) ──
  @HiveField(10)
  double precioCompraPorLote; // lo que pagaste por paquete/caja/tira/saco

  @HiveField(11)
  String nombreLote; // "paquete", "caja", "tira", "saco"

  @HiveField(12)
  double unidadesPorLote; // cuántas unidades base hay en un lote

  @HiveField(13)
  double lotesEnStock; // cuántos lotes tienes (para mostrar al admin)

  Producto({
    required this.categoria,
    required this.marca,
    required this.presentacion,
    required this.precioCompraUnidad,
    required this.stock,
    required this.niveles,
    required this.tipoEstructura,
    this.precioCompraPorLote = 0,
    this.nombreLote = '',
    this.unidadesPorLote = 1,
    this.lotesEnStock = 0,
    this.imagen = '',
    this.imagenUrl = '',
    this.imagenBytes,
  });

  // ── Getters ─────────────────────────────────
  String get nombreDisplay => marca;
  String get subtituloDisplay => presentacion;

  double get precioVentaBase =>
      niveles.isNotEmpty ? niveles.first.precioVenta : 0;

  bool get tieneImagen =>
      (imagenBytes != null && imagenBytes!.isNotEmpty) ||
      imagenUrl.isNotEmpty ||
      imagen.isNotEmpty;

  bool get tieneVentaMayor => niveles.length > 1;

  String get stockLegible {
    if (tipoEstructura == 'peso') {
      return '${stock.toStringAsFixed(2)} kg';
    }
    if (lotesEnStock > 0 && nombreLote.isNotEmpty) {
      return '${stock.toStringAsFixed(0)} und (${lotesEnStock.toStringAsFixed(0)} $nombreLote)';
    }
    return '${stock.toStringAsFixed(0)} und';
  }

  bool get stockBajo {
    if (tipoEstructura == 'peso') return stock < 1.0;
    return stock < 5;
  }

  // ── Recalcular precios de todos los niveles ──
  // precioCompraUnidad = costo por 1 unidad base
  void recalcularNiveles() {
    for (final n in niveles) {
      // Precio venta = costo unitario * cantidad * (1 + margen)
      n.precioVenta = precioCompraUnidad * n.cantidadBase * (1 + n.margen);
    }
  }
}

// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// 🔧 ADAPTER PRODUCTO
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
class ProductoAdapter extends TypeAdapter<Producto> {
  @override
  final int typeId = 0;

  @override
  Producto read(BinaryReader reader) {
    final n = reader.readByte();
    final f = <int, dynamic>{
      for (int i = 0; i < n; i++) reader.readByte(): reader.read(),
    };
    return Producto(
      categoria: f[0] as String? ?? '',
      marca: f[1] as String? ?? '',
      presentacion: f[2] as String? ?? '',
      precioCompraUnidad: f[3] as double? ?? 0,
      stock: f[4] as double? ?? 0,
      imagen: f[5] as String? ?? '',
      imagenUrl: f[6] as String? ?? '',
      imagenBytes: (f[7] as List?)?.cast<int>(),
      niveles: (f[8] as List?)?.cast<NivelVenta>() ?? [],
      tipoEstructura: f[9] as String? ?? 'simple',
      precioCompraPorLote: f[10] as double? ?? 0,
      nombreLote: f[11] as String? ?? '',
      unidadesPorLote: f[12] as double? ?? 1,
      lotesEnStock: f[13] as double? ?? 0,
    );
  }

  @override
  void write(BinaryWriter writer, Producto obj) {
    writer
      ..writeByte(14)
      ..writeByte(0)
      ..write(obj.categoria)
      ..writeByte(1)
      ..write(obj.marca)
      ..writeByte(2)
      ..write(obj.presentacion)
      ..writeByte(3)
      ..write(obj.precioCompraUnidad)
      ..writeByte(4)
      ..write(obj.stock)
      ..writeByte(5)
      ..write(obj.imagen)
      ..writeByte(6)
      ..write(obj.imagenUrl)
      ..writeByte(7)
      ..write(obj.imagenBytes)
      ..writeByte(8)
      ..write(obj.niveles)
      ..writeByte(9)
      ..write(obj.tipoEstructura)
      ..writeByte(10)
      ..write(obj.precioCompraPorLote)
      ..writeByte(11)
      ..write(obj.nombreLote)
      ..writeByte(12)
      ..write(obj.unidadesPorLote)
      ..writeByte(13)
      ..write(obj.lotesEnStock);
  }

  @override
  int get hashCode => typeId.hashCode;
  @override
  bool operator ==(Object o) =>
      identical(this, o) || (o is ProductoAdapter && typeId == o.typeId);
}
