// lib/features/productos/screens/detalle_screen.dart
// Pantalla de detalle al tocar una card del catálogo

import 'package:flutter/material.dart';
import '../models/producto.dart';
import '../widgets/imagen_widget.dart';

class _C {
  static const bg = Color(0xFF0D0D0D);
  static const surface = Color(0xFF1A1A1A);
  static const surface2 = Color(0xFF242424);
  static const accent = Color(0xFF00E676);
  static const textHigh = Color(0xFFEEEEEE);
  static const textMid = Color(0xFF9E9E9E);
  static const textLow = Color(0xFF616161);
  static const danger = Color(0xFFFF5252);
  static const gold = Color(0xFFFFAB00);
}

class DetalleScreen extends StatelessWidget {
  final Producto producto;
  const DetalleScreen({super.key, required this.producto});

  @override
  Widget build(BuildContext context) {
    final p = producto;
    final screenW = MediaQuery.of(context).size.width;
    final imgH = screenW > 800 ? 360.0 : 260.0;

    return Scaffold(
      backgroundColor: _C.bg,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.arrow_back_ios_new,
              color: _C.textHigh,
              size: 18,
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── IMAGEN GRANDE ────────────────
            Stack(
              children: [
                ImagenProducto(
                  producto: p,
                  width: double.infinity,
                  height: imgH,
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(24),
                  ),
                ),
                // Degradado inferior
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  height: 100,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(24),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, _C.bg.withOpacity(0.95)],
                      ),
                    ),
                  ),
                ),
                // Chip categoría sobre imagen
                if (p.categoria.isNotEmpty)
                  Positioned(
                    bottom: 16,
                    left: 20,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _C.accent.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: _C.accent.withOpacity(0.5)),
                      ),
                      child: Text(
                        p.categoria,
                        style: const TextStyle(
                          color: _C.accent,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                // Badge stock bajo
                if (p.stockBajo)
                  Positioned(
                    top: 80,
                    right: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: _C.danger,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        '¡Stock bajo!',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── NOMBRE Y PRESENTACIÓN ──
                  Text(
                    p.marca,
                    style: const TextStyle(
                      color: _C.textHigh,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (p.presentacion.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      p.presentacion,
                      style: const TextStyle(color: _C.textMid, fontSize: 15),
                    ),
                  ],

                  const SizedBox(height: 20),

                  // ── NIVELES DE VENTA ────────
                  _seccionTitulo('Precios de venta'),
                  const SizedBox(height: 10),
                  ...p.niveles.asMap().entries.map((entry) {
                    final i = entry.key;
                    final nivel = entry.value;
                    return _NivelCard(
                      nivel: nivel,
                      esBase: i == 0,
                      precioBase: p.precioCompraUnidad,
                    );
                  }),

                  const SizedBox(height: 20),

                  // ── STOCK ───────────────────
                  _seccionTitulo('Disponibilidad'),
                  const SizedBox(height: 10),
                  _InfoRow(
                    icon: Icons.inventory_2_outlined,
                    label: 'Stock',
                    valor: p.stockLegible,
                    color: p.stockBajo ? _C.danger : _C.accent,
                  ),
                  _InfoRow(
                    icon: Icons.attach_money,
                    label: 'Precio compra (unit.)',
                    valor: 'S/ ${p.precioCompraUnidad.toStringAsFixed(2)}',
                    color: _C.textMid,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _seccionTitulo(String titulo) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 16,
          decoration: BoxDecoration(
            color: _C.accent,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          titulo,
          style: const TextStyle(
            color: _C.textHigh,
            fontSize: 13,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
          ),
        ),
      ],
    );
  }
}

// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// 🏷️ CARD DE NIVEL DE VENTA
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
class _NivelCard extends StatelessWidget {
  final NivelVenta nivel;
  final bool esBase;
  final double precioBase;

  const _NivelCard({
    required this.nivel,
    required this.esBase,
    required this.precioBase,
  });

  @override
  Widget build(BuildContext context) {
    final gananciaPorNivel =
        nivel.precioVenta - (precioBase * nivel.cantidadBase);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: esBase ? _C.accent.withOpacity(0.4) : _C.gold.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          // Ícono nivel
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: esBase
                  ? _C.accent.withOpacity(0.15)
                  : _C.gold.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              _iconoNivel(nivel.nombre),
              color: esBase ? _C.accent : _C.gold,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      nivel.nombre,
                      style: const TextStyle(
                        color: _C.textHigh,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(width: 6),
                    if (nivel.cantidadBase > 1)
                      Text(
                        'x${nivel.cantidadBase % 1 == 0 ? nivel.cantidadBase.toInt() : nivel.cantidadBase}',
                        style: const TextStyle(color: _C.textLow, fontSize: 12),
                      ),
                  ],
                ),
                Text(
                  'Ganancia: S/ ${gananciaPorNivel.toStringAsFixed(2)}  '
                  '·  Margen: ${(nivel.margen * 100).toStringAsFixed(0)}%',
                  style: const TextStyle(color: _C.textLow, fontSize: 11),
                ),
              ],
            ),
          ),
          // Precio
          Text(
            'S/ ${nivel.precioVenta.toStringAsFixed(2)}',
            style: TextStyle(
              color: esBase ? _C.accent : _C.gold,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconoNivel(String nombre) {
    final n = nombre.toLowerCase();
    if (n.contains('caja')) return Icons.inventory_2_outlined;
    if (n.contains('paquete')) return Icons.shopping_bag_outlined;
    if (n.contains('arroba') || n.contains('kg')) return Icons.scale_outlined;
    return Icons.shopping_cart_outlined;
  }
}

// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String valor;
  final Color color;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.valor,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, color: _C.textLow, size: 16),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: const TextStyle(color: _C.textMid, fontSize: 13),
          ),
          Text(
            valor,
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
