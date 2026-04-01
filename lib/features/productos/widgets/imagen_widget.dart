// lib/features/productos/widgets/imagen_widget.dart
// Widget reutilizable que muestra la imagen correcta según lo disponible

import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/producto.dart';

class ImagenProducto extends StatelessWidget {
  final Producto producto;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  const ImagenProducto({
    super.key,
    required this.producto,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    Widget img = _buildImagen();

    if (borderRadius != null) {
      img = ClipRRect(borderRadius: borderRadius!, child: img);
    }

    return SizedBox(width: width, height: height, child: img);
  }

  Widget _buildImagen() {
    final p = producto;

    // 1️⃣ Prioridad: bytes (subidos desde web)
    if (p.imagenBytes != null && p.imagenBytes!.isNotEmpty) {
      return Image.memory(
        Uint8List.fromList(p.imagenBytes!),
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    }

    // 2️⃣ URL externa
    if (p.imagenUrl.isNotEmpty) {
      return Image.network(
        p.imagenUrl,
        fit: fit,
        width: width,
        height: height,
        loadingBuilder: (_, child, progress) =>
            progress == null ? child : _loading(),
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    }

    // 3️⃣ Placeholder
    return _placeholder();
  }

  Widget _placeholder() {
    return Container(
      color: const Color(0xFF242424),
      child: const Center(
        child: Icon(
          Icons.storefront_outlined,
          color: Color(0xFF616161),
          size: 40,
        ),
      ),
    );
  }

  Widget _loading() {
    return Container(
      color: const Color(0xFF242424),
      child: const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Color(0xFF00E676),
          ),
        ),
      ),
    );
  }
}
