import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../models/producto.dart';
import '../widgets/imagen_widget.dart';
import 'detalle_screen.dart';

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

class CatalogoScreen extends StatefulWidget {
  const CatalogoScreen({super.key});
  @override
  State<CatalogoScreen> createState() => _CatalogoScreenState();
}

class _CatalogoScreenState extends State<CatalogoScreen> {
  late final Box _box;
  String _busqueda = '';
  String _categoriaActiva = '';

  @override
  void initState() {
    super.initState();
    _box = Hive.box('productos');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.bg,
      appBar: _buildAppBar(),
      body: ValueListenableBuilder<Box>(
        valueListenable: _box.listenable(),
        builder: (context, box, _) {
          final todos = box.values.cast<Producto>().toList();

          final categorias =
              todos
                  .map((p) => p.categoria)
                  .where((c) => c.isNotEmpty)
                  .toSet()
                  .toList()
                ..sort();

          final filtrados = todos.where((p) {
            final q = _busqueda.toLowerCase();
            return q.isEmpty ||
                p.marca.toLowerCase().contains(q) ||
                p.categoria.toLowerCase().contains(q) ||
                p.presentacion.toLowerCase().contains(q);
          }).toList();

          final visibles = _categoriaActiva.isEmpty
              ? filtrados
              : filtrados
                    .where((p) => p.categoria == _categoriaActiva)
                    .toList();

          final Map<String, List<Producto>> porCategoria = {};
          for (final p in visibles) {
            final cat = p.categoria.isNotEmpty ? p.categoria : 'Sin categoría';
            porCategoria.putIfAbsent(cat, () => []).add(p);
          }
          final cats = porCategoria.keys.toList()..sort();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildBuscador(),
              if (categorias.isNotEmpty) _buildChips(categorias),
              Expanded(
                child: visibles.isEmpty
                    ? _buildVacio()
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 24),
                        itemCount: cats.length,
                        itemBuilder: (_, i) =>
                            _buildSeccion(cats[i], porCategoria[cats[i]]!),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  AppBar _buildAppBar() => AppBar(
    backgroundColor: _C.bg,
    elevation: 0,
    title: RichText(
      text: const TextSpan(
        children: [
          TextSpan(
            text: 'MI ',
            style: TextStyle(
              color: _C.textHigh,
              fontSize: 22,
              fontWeight: FontWeight.w300,
              letterSpacing: 4,
            ),
          ),
          TextSpan(
            text: 'TIENDA',
            style: TextStyle(
              color: _C.accent,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: 4,
            ),
          ),
        ],
      ),
    ),
    actions: [
      IconButton(
        icon: const Icon(
          Icons.admin_panel_settings_outlined,
          color: _C.textMid,
        ),
        onPressed: () => _mostrarLogin(context),
      ),
    ],
  );

  Widget _buildBuscador() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
    child: TextField(
      onChanged: (v) => setState(() => _busqueda = v),
      style: const TextStyle(color: _C.textHigh),
      decoration: InputDecoration(
        hintText: 'Buscar marca, categoría, presentación...',
        hintStyle: const TextStyle(color: _C.textLow),
        prefixIcon: const Icon(Icons.search, color: _C.textMid, size: 20),
        filled: true,
        fillColor: _C.surface2,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    ),
  );

  Widget _buildChips(List<String> categorias) => SizedBox(
    height: 40,
    child: ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: _Chip(
            label: 'Todas',
            activo: _categoriaActiva.isEmpty,
            onTap: () => setState(() => _categoriaActiva = ''),
          ),
        ),
        ...categorias.map(
          (cat) => Padding(
            padding: const EdgeInsets.only(right: 8),
            child: _Chip(
              label: cat,
              activo: _categoriaActiva == cat,
              onTap: () => setState(
                () => _categoriaActiva = _categoriaActiva == cat ? '' : cat,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _buildSeccion(String categoria, List<Producto> productos) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
        child: Row(
          children: [
            Container(
              width: 3,
              height: 18,
              decoration: BoxDecoration(
                color: _C.accent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              categoria.toUpperCase(),
              style: const TextStyle(
                color: _C.textHigh,
                fontSize: 14,
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${productos.length}',
              style: const TextStyle(color: _C.textLow, fontSize: 12),
            ),
          ],
        ),
      ),
      SizedBox(
        height: 210,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: productos.length,
          itemBuilder: (context, i) => Padding(
            padding: const EdgeInsets.only(right: 12),
            child: _ProductoCard(
              producto: productos[i],
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DetalleScreen(producto: productos[i]),
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );

  Widget _buildVacio() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.storefront_outlined, size: 64, color: _C.textLow),
        const SizedBox(height: 12),
        const Text(
          'Sin productos',
          style: TextStyle(color: _C.textMid, fontSize: 16),
        ),
      ],
    ),
  );

  void _mostrarLogin(BuildContext context) {
    final pin = TextEditingController();
    void entrar() {
      if (pin.text == '1234') {
        Navigator.pop(context);
        Navigator.pushNamed(context, '/admin');
      }
    }

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _C.surface,
        title: const Text('Acceso Admin', style: TextStyle(color: _C.textHigh)),
        content: TextField(
          controller: pin,
          obscureText: true,
          autofocus: true,
          keyboardType: TextInputType.number,
          style: const TextStyle(color: _C.textHigh),
          onSubmitted: (_) => entrar(), // ✅ Enter entra
          decoration: InputDecoration(
            labelText: 'PIN',
            labelStyle: const TextStyle(color: _C.textMid),
            filled: true,
            fillColor: _C.surface2,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar', style: TextStyle(color: _C.textMid)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _C.accent,
              foregroundColor: Colors.black,
            ),
            onPressed: entrar,
            child: const Text(
              'Entrar',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
class _ProductoCard extends StatelessWidget {
  final Producto producto;
  final VoidCallback onTap;
  const _ProductoCard({required this.producto, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = producto;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 145,
        decoration: BoxDecoration(
          color: _C.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: p.stockBajo
                ? _C.danger.withOpacity(0.5)
                : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 6,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(14),
                    ),
                    child: ImagenProducto(
                      producto: p,
                      width: double.infinity,
                      height: double.infinity,
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    height: 48,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            _C.surface.withOpacity(0.9),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (p.stockBajo)
                    Positioned(
                      top: 6,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: _C.danger,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: const Text(
                          '¡Bajo!',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  // Badge "mayor" si tiene más de 1 nivel
                  if (p.tieneVentaMayor)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: _C.gold.withOpacity(0.9),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: const Text(
                          'MAYOR',
                          style: TextStyle(
                            color: Colors.black,
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      p.nombreDisplay,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: _C.textHigh,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    if (p.subtituloDisplay.isNotEmpty)
                      Text(
                        p.subtituloDisplay,
                        maxLines: 1,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: _C.textLow, fontSize: 10),
                      ),
                    Text(
                      'S/ ${p.precioVentaBase.toStringAsFixed(2)}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: _C.accent,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool activo;
  final VoidCallback onTap;
  const _Chip({required this.label, required this.activo, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: activo ? _C.accent : _C.surface2,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: activo ? Colors.black : _C.textMid,
            fontSize: 12,
            fontWeight: activo ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
