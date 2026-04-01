import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:image_picker/image_picker.dart';

import '../models/producto.dart';
import '../widgets/imagen_widget.dart';

const _tiposEstructura = [
  {
    'valor': 'simple',
    'label': 'Simple (solo unidades sueltas)',
    'icono': '🛍️',
  },
  {'valor': 'paquete', 'label': 'Paquete (unidad + paquete)', 'icono': '📦'},
  {'valor': 'caja', 'label': 'Caja (unidad + paquete + caja)', 'icono': '🗃️'},
  {
    'valor': 'peso',
    'label': 'Peso/Saco (kg + arroba + saco...)',
    'icono': '⚖️',
  },
];

// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// Modelo temporal de un nivel en el formulario
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
class _NivelForm {
  final String nombre;
  final TextEditingController margenCtrl;
  final TextEditingController precioCtrl;
  bool usaPrecioDirecto; // false = margen, true = precio directo

  _NivelForm({
    required this.nombre,
    String margen = '0.20',
    String precio = '',
    this.usaPrecioDirecto = false,
  }) : margenCtrl = TextEditingController(text: margen),
       precioCtrl = TextEditingController(text: precio);

  // Calcula el margen real según el modo activo
  double margenEfectivo(double precioCompraUnidad, double cantidadBase) {
    if (usaPrecioDirecto) {
      final pv = double.tryParse(precioCtrl.text) ?? 0;
      final costo = precioCompraUnidad * cantidadBase;
      if (costo <= 0) return 0;
      return (pv / costo) - 1;
    }
    return double.tryParse(margenCtrl.text) ?? 0.20;
  }

  // Para mostrar preview del precio
  double precioPreview(double precioCompraUnidad, double cantidadBase) {
    if (usaPrecioDirecto) {
      return double.tryParse(precioCtrl.text) ?? 0;
    }
    final m = double.tryParse(margenCtrl.text) ?? 0;
    return precioCompraUnidad * cantidadBase * (1 + m);
  }
}

class ProductosScreen extends StatefulWidget {
  const ProductosScreen({super.key});
  @override
  State<ProductosScreen> createState() => _ProductosScreenState();
}

class _ProductosScreenState extends State<ProductosScreen> {
  late final Box _box;

  @override
  void initState() {
    super.initState();
    _box = Hive.box('productos');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),
      appBar: AppBar(
        title: const Text('ADMIN — Productos'),
        backgroundColor: const Color(0xFF1A1A1A),
        foregroundColor: const Color(0xFFEEEEEE),
      ),
      body: ValueListenableBuilder<Box>(
        valueListenable: _box.listenable(),
        builder: (context, box, _) {
          final productos = box.values.cast<Producto>().toList();
          if (productos.isEmpty) {
            return const Center(
              child: Text(
                'Sin productos.\nPresiona + para agregar.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: productos.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, i) => _ProductoTile(
              producto: productos[i],
              onEditar: () =>
                  _mostrarFormulario(context, producto: productos[i]),
              onEliminar: () => _confirmarEliminar(context, productos[i]),
              onImagen: () => _elegirImagen(context, productos[i]),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _mostrarFormulario(context),
        backgroundColor: const Color(0xFF00E676),
        foregroundColor: Colors.black,
        child: const Icon(Icons.add),
      ),
    );
  }

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // 📝 FORMULARIO
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  void _mostrarFormulario(BuildContext context, {Producto? producto}) {
    final esEdicion = producto != null;

    final marca = TextEditingController(text: esEdicion ? producto.marca : '');
    final categoria = TextEditingController(
      text: esEdicion ? producto.categoria : '',
    );
    final presentacion = TextEditingController(
      text: esEdicion ? producto.presentacion : '',
    );
    String tipoEstructura = esEdicion ? producto.tipoEstructura : 'simple';

    final precioLote = TextEditingController(
      text: esEdicion ? producto.precioCompraPorLote.toString() : '',
    );
    final nombreLote = TextEditingController(
      text: esEdicion ? producto.nombreLote : '',
    );
    final unidadesPorLote = TextEditingController(
      text: esEdicion ? producto.unidadesPorLote.toString() : '',
    );
    final lotesComprados = TextEditingController(
      text: esEdicion && producto.lotesEnStock > 0
          ? producto.lotesEnStock.toString()
          : '',
    );
    final unidadesPorPaquete = TextEditingController(
      text: esEdicion && tipoEstructura == 'caja' && producto.niveles.length > 1
          ? producto.niveles[1].cantidadBase.toString()
          : '',
    );
    final nivel2Nombre = TextEditingController(
      text: esEdicion && producto.niveles.length > 1
          ? producto.niveles[1].nombre
          : 'Arroba',
    );
    final nivel2Cantidad = TextEditingController(
      text: esEdicion && producto.niveles.length > 1
          ? producto.niveles[1].cantidadBase.toString()
          : '11.5',
    );
    final nivel3Nombre = TextEditingController(
      text: esEdicion && producto.niveles.length > 2
          ? producto.niveles[2].nombre
          : 'Saco',
    );
    final nivel3Cantidad = TextEditingController(
      text: esEdicion && producto.niveles.length > 2
          ? producto.niveles[2].cantidadBase.toString()
          : '50',
    );

    // ── Niveles de precio ──
    _NivelForm nivelForm(int idx, String nombre, double cantDefault) {
      if (esEdicion && producto.niveles.length > idx) {
        final n = producto.niveles[idx];
        // Detecta si fue ingresado como precio directo
        // (margen negativo o muy alto es señal, pero guardamos como precio)
        return _NivelForm(
          nombre: n.nombre,
          margen: n.margen.toStringAsFixed(4),
          precio: n.precioVenta.toStringAsFixed(2),
          usaPrecioDirecto: false,
        );
      }
      return _NivelForm(nombre: nombre);
    }

    final n1 = nivelForm(0, 'Unidad', 1);
    final n2 = nivelForm(1, 'Paquete', 1);
    final n3 = nivelForm(2, 'Caja', 1);

    final categoriasExistentes =
        _box.values
            .cast<Producto>()
            .map((p) => p.categoria)
            .where((c) => c.isNotEmpty)
            .toSet()
            .toList()
          ..sort();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDialog) {
          // Calcula precio unitario en tiempo real para previews
          final pc = double.tryParse(precioLote.text) ?? 0;
          final ul = double.tryParse(unidadesPorLote.text) ?? 1;
          final upq = double.tryParse(unidadesPorPaquete.text) ?? 1;
          double precioUnitario = 0;
          if (tipoEstructura == 'simple') precioUnitario = pc;
          if (tipoEstructura == 'paquete')
            precioUnitario = ul > 0 ? pc / ul : 0;
          if (tipoEstructura == 'caja')
            precioUnitario = (ul * upq) > 0 ? pc / (ul * upq) : 0;
          if (tipoEstructura == 'peso') precioUnitario = ul > 0 ? pc / ul : 0;

          // ── Helpers ──────────────────────────
          Widget seccion(String t) => Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 6),
            child: Row(
              children: [
                Container(
                  width: 3,
                  height: 14,
                  decoration: BoxDecoration(
                    color: const Color(0xFF00E676),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  t,
                  style: const TextStyle(
                    color: Color(0xFF00E676),
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          );

          Widget campo(
            TextEditingController c,
            String label, {
            TextInputType tipo = TextInputType.text,
            String? hint,
          }) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: TextField(
              controller: c,
              keyboardType: tipo,
              textInputAction: TextInputAction.next,
              onChanged: (_) => setDialog(() {}), // refresca preview
              style: const TextStyle(color: Color(0xFFEEEEEE)),
              decoration: InputDecoration(
                labelText: label,
                hintText: hint,
                labelStyle: const TextStyle(color: Color(0xFF9E9E9E)),
                hintStyle: const TextStyle(color: Color(0xFF616161)),
                filled: true,
                fillColor: const Color(0xFF242424),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          );

          // ── Widget de nivel con toggle ────────
          Widget nivelWidget(_NivelForm nf, double cantBase, String label) {
            final preview = nf.precioPreview(precioUnitario, cantBase);
            final costoNivel = precioUnitario * cantBase;

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF242424),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFF00E676).withOpacity(0.25),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header del nivel
                  Row(
                    children: [
                      Text(
                        label,
                        style: const TextStyle(
                          color: Color(0xFF00E676),
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      // Costo del nivel
                      if (costoNivel > 0)
                        Text(
                          'Costo: S/${costoNivel.toStringAsFixed(3)}',
                          style: const TextStyle(
                            color: Color(0xFF616161),
                            fontSize: 11,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Toggle modo
                  Row(
                    children: [
                      _ModoToggle(
                        usaPrecioDirecto: nf.usaPrecioDirecto,
                        onChanged: (v) =>
                            setDialog(() => nf.usaPrecioDirecto = v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Campo según modo
                  if (!nf.usaPrecioDirecto)
                    TextField(
                      controller: nf.margenCtrl,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      onChanged: (_) => setDialog(() {}),
                      style: const TextStyle(color: Color(0xFFEEEEEE)),
                      decoration: InputDecoration(
                        labelText: 'Margen (ej: 0.30 = 30%)',
                        labelStyle: const TextStyle(color: Color(0xFF9E9E9E)),
                        filled: true,
                        fillColor: const Color(0xFF1A1A1A),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    )
                  else
                    TextField(
                      controller: nf.precioCtrl,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      onChanged: (_) => setDialog(() {}),
                      style: const TextStyle(
                        color: Color(0xFF00E676),
                        fontWeight: FontWeight.bold,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Precio de venta directo (S/)',
                        prefixText: 'S/ ',
                        prefixStyle: const TextStyle(color: Color(0xFF00E676)),
                        labelStyle: const TextStyle(color: Color(0xFF9E9E9E)),
                        filled: true,
                        fillColor: const Color(0xFF1A1A1A),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),

                  // Preview precio resultante
                  if (preview > 0) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00E676).withOpacity(0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Precio de venta:',
                            style: TextStyle(
                              color: Color(0xFF9E9E9E),
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            'S/ ${preview.toStringAsFixed(2)}',
                            style: const TextStyle(
                              color: Color(0xFF00E676),
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            );
          }

          return AlertDialog(
            backgroundColor: const Color(0xFF1A1A1A),
            title: Text(
              esEdicion ? 'Editar producto' : 'Nuevo producto',
              style: const TextStyle(color: Color(0xFFEEEEEE)),
            ),
            content: SizedBox(
              width: 520,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ── 1. IDENTIFICACIÓN ────────
                    seccion('1. IDENTIFICACIÓN'),
                    campo(marca, 'Marca (San Luis, Suave...)'),
                    campo(categoria, 'Categoría (Aguas, Gaseosas...)'),
                    if (categoriasExistentes.isNotEmpty)
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: categoriasExistentes
                            .map(
                              (c) => ActionChip(
                                label: Text(
                                  c,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: Color(0xFFEEEEEE),
                                  ),
                                ),
                                backgroundColor: const Color(0xFF242424),
                                onPressed: () {
                                  categoria.text = c;
                                  setDialog(() {});
                                },
                                padding: EdgeInsets.zero,
                                visualDensity: VisualDensity.compact,
                              ),
                            )
                            .toList(),
                      ),
                    const SizedBox(height: 4),
                    campo(
                      presentacion,
                      'Presentación (750ml, x2 rollos, 1kg...)',
                    ),

                    // ── 2. TIPO ──────────────────
                    seccion('2. TIPO DE PRODUCTO'),
                    ...(_tiposEstructura.map((t) {
                      final val = t['valor'] as String;
                      final activo = tipoEstructura == val;
                      return GestureDetector(
                        onTap: () => setDialog(() => tipoEstructura = val),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: activo
                                ? const Color(0xFF00E676).withOpacity(0.12)
                                : const Color(0xFF242424),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: activo
                                  ? const Color(0xFF00E676)
                                  : Colors.transparent,
                            ),
                          ),
                          child: Row(
                            children: [
                              Text(
                                t['icono'] as String,
                                style: const TextStyle(fontSize: 18),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  t['label'] as String,
                                  style: TextStyle(
                                    color: activo
                                        ? const Color(0xFF00E676)
                                        : const Color(0xFF9E9E9E),
                                    fontSize: 13,
                                    fontWeight: activo
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                  ),
                                ),
                              ),
                              if (activo)
                                const Icon(
                                  Icons.check_circle,
                                  color: Color(0xFF00E676),
                                  size: 18,
                                ),
                            ],
                          ),
                        ),
                      );
                    })),

                    // ── 3. COMPRA ────────────────
                    seccion('3. DATOS DE COMPRA'),

                    if (tipoEstructura == 'simple') ...[
                      campo(
                        precioLote,
                        'Precio compra por unidad (S/)',
                        tipo: TextInputType.number,
                      ),
                      campo(
                        lotesComprados,
                        'Cantidad de unidades compradas',
                        tipo: TextInputType.number,
                      ),
                    ],

                    if (tipoEstructura == 'paquete') ...[
                      campo(
                        nombreLote,
                        'Nombre del lote',
                        hint: 'ej: paquete, tira, caja',
                      ),
                      campo(
                        precioLote,
                        'Precio compra por ${nombreLote.text.isNotEmpty ? nombreLote.text : "paquete"} (S/)',
                        tipo: TextInputType.number,
                      ),
                      campo(
                        unidadesPorLote,
                        'Unidades por ${nombreLote.text.isNotEmpty ? nombreLote.text : "paquete"}',
                        tipo: TextInputType.number,
                        hint: 'ej: 24',
                      ),
                      campo(
                        lotesComprados,
                        '¿Cuántos ${nombreLote.text.isNotEmpty ? nombreLote.text : "paquetes"} compraste?',
                        tipo: TextInputType.number,
                      ),
                      if (precioUnitario > 0)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            'Costo por unidad: S/ ${precioUnitario.toStringAsFixed(3)}',
                            style: const TextStyle(
                              color: Color(0xFF9E9E9E),
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],

                    if (tipoEstructura == 'caja') ...[
                      campo(
                        precioLote,
                        'Precio compra por caja (S/)',
                        tipo: TextInputType.number,
                      ),
                      campo(
                        unidadesPorLote,
                        'Paquetes por caja',
                        tipo: TextInputType.number,
                        hint: 'ej: 10',
                      ),
                      campo(
                        unidadesPorPaquete,
                        'Unidades por paquete',
                        tipo: TextInputType.number,
                        hint: 'ej: 10',
                      ),
                      campo(
                        lotesComprados,
                        '¿Cuántas cajas compraste?',
                        tipo: TextInputType.number,
                      ),
                      if (precioUnitario > 0)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            'Costo por unidad: S/ ${precioUnitario.toStringAsFixed(3)}',
                            style: const TextStyle(
                              color: Color(0xFF9E9E9E),
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],

                    if (tipoEstructura == 'peso') ...[
                      campo(
                        precioLote,
                        'Precio compra por saco/costal (S/)',
                        tipo: TextInputType.number,
                      ),
                      campo(
                        unidadesPorLote,
                        'Kilos por saco',
                        tipo: TextInputType.number,
                        hint: 'ej: 50',
                      ),
                      campo(
                        lotesComprados,
                        '¿Cuántos sacos compraste?',
                        tipo: TextInputType.number,
                      ),
                      if (precioUnitario > 0)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            'Costo por kg: S/ ${precioUnitario.toStringAsFixed(3)}',
                            style: const TextStyle(
                              color: Color(0xFF9E9E9E),
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],

                    // ── 4. PRECIOS DE VENTA ──────
                    seccion('4. PRECIOS DE VENTA'),
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Text(
                        'Elige margen % o ingresa el precio directo que quieres cobrar.',
                        style: TextStyle(
                          color: Color(0xFF616161),
                          fontSize: 11,
                        ),
                      ),
                    ),

                    if (tipoEstructura == 'simple')
                      nivelWidget(n1, 1, 'Unidad'),

                    if (tipoEstructura == 'paquete') ...[
                      nivelWidget(n1, 1, 'Unidad'),
                      nivelWidget(
                        n2,
                        ul,
                        nombreLote.text.isNotEmpty
                            ? nombreLote.text
                            : 'Paquete',
                      ),
                    ],

                    if (tipoEstructura == 'caja') ...[
                      nivelWidget(n1, 1, 'Unidad'),
                      nivelWidget(n2, upq, 'Paquete'),
                      nivelWidget(n3, ul * upq, 'Caja'),
                    ],

                    if (tipoEstructura == 'peso') ...[
                      nivelWidget(n1, 1, 'Kilo'),
                      // Nivel arroba
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF242424),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFFFAB00).withOpacity(0.25),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Nivel 2',
                              style: TextStyle(
                                color: Color(0xFFFFAB00),
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(child: campo(nivel2Nombre, 'Nombre')),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: campo(
                                    nivel2Cantidad,
                                    'Kg',
                                    tipo: TextInputType.number,
                                  ),
                                ),
                              ],
                            ),
                            nivelWidget(
                              n2,
                              double.tryParse(nivel2Cantidad.text) ?? 11.5,
                              nivel2Nombre.text.isNotEmpty
                                  ? nivel2Nombre.text
                                  : 'Arroba',
                            ),
                          ],
                        ),
                      ),
                      // Nivel saco
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF242424),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFF40C4FF).withOpacity(0.25),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Nivel 3',
                              style: TextStyle(
                                color: Color(0xFF40C4FF),
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(child: campo(nivel3Nombre, 'Nombre')),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: campo(
                                    nivel3Cantidad,
                                    'Kg',
                                    tipo: TextInputType.number,
                                  ),
                                ),
                              ],
                            ),
                            nivelWidget(
                              n3,
                              double.tryParse(nivel3Cantidad.text) ?? ul,
                              nivel3Nombre.text.isNotEmpty
                                  ? nivel3Nombre.text
                                  : 'Saco',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'Cancelar',
                  style: TextStyle(color: Color(0xFF9E9E9E)),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00E676),
                  foregroundColor: Colors.black,
                ),
                onPressed: () => _guardar(
                  context,
                  esEdicion: esEdicion,
                  original: producto,
                  marca: marca,
                  categoria: categoria,
                  presentacion: presentacion,
                  tipoEstructura: tipoEstructura,
                  precioLote: precioLote,
                  nombreLote: nombreLote,
                  unidadesPorLote: unidadesPorLote,
                  unidadesPorPaquete: unidadesPorPaquete,
                  lotesComprados: lotesComprados,
                  n1: n1,
                  n2: n2,
                  n3: n3,
                  nivel2Nombre: nivel2Nombre,
                  nivel2Cantidad: nivel2Cantidad,
                  nivel3Nombre: nivel3Nombre,
                  nivel3Cantidad: nivel3Cantidad,
                  precioUnitario: precioUnitario,
                  ul: ul,
                  upq: upq,
                ),
                child: Text(esEdicion ? 'Actualizar' : 'Guardar'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _guardar(
    BuildContext context, {
    required bool esEdicion,
    required Producto? original,
    required TextEditingController marca,
    required TextEditingController categoria,
    required TextEditingController presentacion,
    required String tipoEstructura,
    required TextEditingController precioLote,
    required TextEditingController nombreLote,
    required TextEditingController unidadesPorLote,
    required TextEditingController unidadesPorPaquete,
    required TextEditingController lotesComprados,
    required _NivelForm n1,
    required _NivelForm n2,
    required _NivelForm n3,
    required TextEditingController nivel2Nombre,
    required TextEditingController nivel2Cantidad,
    required TextEditingController nivel3Nombre,
    required TextEditingController nivel3Cantidad,
    required double precioUnitario,
    required double ul,
    required double upq,
  }) {
    final pc = double.tryParse(precioLote.text) ?? 0;
    final lc = double.tryParse(lotesComprados.text) ?? 0;

    double stockTotal;
    double lotesEnStock;
    String nomLote;
    double unidLote;
    List<NivelVenta> niveles;

    switch (tipoEstructura) {
      case 'simple':
        stockTotal = lc;
        lotesEnStock = lc;
        nomLote = 'unidad';
        unidLote = 1;
        niveles = [
          NivelVenta(
            nombre: 'Unidad',
            cantidadBase: 1,
            margen: n1.margenEfectivo(precioUnitario, 1),
            precioVenta: n1.precioPreview(precioUnitario, 1),
          ),
        ];
        break;

      case 'paquete':
        stockTotal = lc * ul;
        lotesEnStock = lc;
        nomLote = nombreLote.text.trim().isNotEmpty
            ? nombreLote.text.trim()
            : 'paquete';
        unidLote = ul;
        niveles = [
          NivelVenta(
            nombre: 'Unidad',
            cantidadBase: 1,
            margen: n1.margenEfectivo(precioUnitario, 1),
            precioVenta: n1.precioPreview(precioUnitario, 1),
          ),
          NivelVenta(
            nombre: nomLote,
            cantidadBase: ul,
            margen: n2.margenEfectivo(precioUnitario, ul),
            precioVenta: n2.precioPreview(precioUnitario, ul),
          ),
        ];
        break;

      case 'caja':
        final unidPorCaja = ul * upq;
        stockTotal = lc * unidPorCaja;
        lotesEnStock = lc;
        nomLote = 'caja';
        unidLote = unidPorCaja;
        niveles = [
          NivelVenta(
            nombre: 'Unidad',
            cantidadBase: 1,
            margen: n1.margenEfectivo(precioUnitario, 1),
            precioVenta: n1.precioPreview(precioUnitario, 1),
          ),
          NivelVenta(
            nombre: 'Paquete',
            cantidadBase: upq,
            margen: n2.margenEfectivo(precioUnitario, upq),
            precioVenta: n2.precioPreview(precioUnitario, upq),
          ),
          NivelVenta(
            nombre: 'Caja',
            cantidadBase: unidPorCaja,
            margen: n3.margenEfectivo(precioUnitario, unidPorCaja),
            precioVenta: n3.precioPreview(precioUnitario, unidPorCaja),
          ),
        ];
        break;

      case 'peso':
      default:
        stockTotal = lc * ul;
        lotesEnStock = lc;
        nomLote = 'saco';
        unidLote = ul;
        final n2nombre = nivel2Nombre.text.trim().isNotEmpty
            ? nivel2Nombre.text.trim()
            : 'Arroba';
        final n2cant = double.tryParse(nivel2Cantidad.text) ?? 11.5;
        final n3nombre = nivel3Nombre.text.trim().isNotEmpty
            ? nivel3Nombre.text.trim()
            : 'Saco';
        final n3cant = double.tryParse(nivel3Cantidad.text) ?? ul;
        niveles = [
          NivelVenta(
            nombre: 'Kilo',
            cantidadBase: 1,
            margen: n1.margenEfectivo(precioUnitario, 1),
            precioVenta: n1.precioPreview(precioUnitario, 1),
          ),
          NivelVenta(
            nombre: n2nombre,
            cantidadBase: n2cant,
            margen: n2.margenEfectivo(precioUnitario, n2cant),
            precioVenta: n2.precioPreview(precioUnitario, n2cant),
          ),
          NivelVenta(
            nombre: n3nombre,
            cantidadBase: n3cant,
            margen: n3.margenEfectivo(precioUnitario, n3cant),
            precioVenta: n3.precioPreview(precioUnitario, n3cant),
          ),
        ];
        break;
    }

    final nuevo = Producto(
      marca: marca.text.trim(),
      categoria: categoria.text.trim(),
      presentacion: presentacion.text.trim(),
      precioCompraUnidad: precioUnitario,
      stock: stockTotal,
      tipoEstructura: tipoEstructura,
      precioCompraPorLote: pc,
      nombreLote: nomLote,
      unidadesPorLote: unidLote,
      lotesEnStock: lotesEnStock,
      niveles: niveles,
      imagen: original?.imagen ?? '',
      imagenUrl: original?.imagenUrl ?? '',
      imagenBytes: original?.imagenBytes,
    );

    if (esEdicion && original != null) {
      original
        ..marca = nuevo.marca
        ..categoria = nuevo.categoria
        ..presentacion = nuevo.presentacion
        ..precioCompraUnidad = nuevo.precioCompraUnidad
        ..stock = nuevo.stock
        ..tipoEstructura = nuevo.tipoEstructura
        ..precioCompraPorLote = nuevo.precioCompraPorLote
        ..nombreLote = nuevo.nombreLote
        ..unidadesPorLote = nuevo.unidadesPorLote
        ..lotesEnStock = nuevo.lotesEnStock
        ..niveles = nuevo.niveles
        ..save();
    } else {
      _box.add(nuevo);
    }
    Navigator.pop(context);
  }

  // ── Imagen ──────────────────────────────────
  void _elegirImagen(BuildContext context, Producto p) {
    final urlCtrl = TextEditingController(text: p.imagenUrl);
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A1A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 16),
            const Text(
              'Imagen del producto',
              style: TextStyle(
                color: Color(0xFFEEEEEE),
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFF242424),
                child: Icon(Icons.upload_file, color: Color(0xFF00E676)),
              ),
              title: const Text(
                'Subir imagen',
                style: TextStyle(color: Color(0xFFEEEEEE)),
              ),
              onTap: () async {
                Navigator.pop(context);
                final f = await ImagePicker().pickImage(
                  source: ImageSource.gallery,
                  imageQuality: 80,
                  maxWidth: 800,
                );
                if (f == null) return;
                p
                  ..imagenBytes = await f.readAsBytes()
                  ..imagenUrl = ''
                  ..imagen = '';
                await p.save();
              },
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFF242424),
                child: Icon(Icons.link, color: Color(0xFFFFAB00)),
              ),
              title: const Text(
                'Pegar URL',
                style: TextStyle(color: Color(0xFFEEEEEE)),
              ),
              onTap: () {
                Navigator.pop(context);
                showDialog(
                  context: context,
                  builder: (_) => AlertDialog(
                    backgroundColor: const Color(0xFF1A1A1A),
                    title: const Text(
                      'URL de imagen',
                      style: TextStyle(color: Color(0xFFEEEEEE)),
                    ),
                    content: TextField(
                      controller: urlCtrl,
                      style: const TextStyle(color: Color(0xFFEEEEEE)),
                      onSubmitted: (_) async {
                        p
                          ..imagenUrl = urlCtrl.text.trim()
                          ..imagenBytes = null
                          ..imagen = '';
                        await p.save();
                        Navigator.pop(context);
                      },
                      decoration: const InputDecoration(
                        hintText: 'https://...',
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text(
                          'Cancelar',
                          style: TextStyle(color: Color(0xFF9E9E9E)),
                        ),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00E676),
                          foregroundColor: Colors.black,
                        ),
                        onPressed: () async {
                          p
                            ..imagenUrl = urlCtrl.text.trim()
                            ..imagenBytes = null
                            ..imagen = '';
                          await p.save();
                          Navigator.pop(context);
                        },
                        child: const Text('Guardar'),
                      ),
                    ],
                  ),
                );
              },
            ),
            if (p.tieneImagen)
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFF242424),
                  child: Icon(Icons.delete_outline, color: Color(0xFFFF5252)),
                ),
                title: const Text(
                  'Eliminar imagen',
                  style: TextStyle(color: Color(0xFFFF5252)),
                ),
                onTap: () async {
                  Navigator.pop(context);
                  p
                    ..imagenBytes = null
                    ..imagenUrl = ''
                    ..imagen = '';
                  await p.save();
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _confirmarEliminar(BuildContext context, Producto p) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: const Text(
          'Eliminar producto',
          style: TextStyle(color: Color(0xFFEEEEEE)),
        ),
        content: Text(
          '¿Eliminar "${p.nombreDisplay}"?',
          style: const TextStyle(color: Color(0xFF9E9E9E)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Cancelar',
              style: TextStyle(color: Color(0xFF9E9E9E)),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF5252),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              p.delete();
              Navigator.pop(context);
            },
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }
}

// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// 🔘 TOGGLE MODO PRECIO
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
class _ModoToggle extends StatelessWidget {
  final bool usaPrecioDirecto;
  final ValueChanged<bool> onChanged;

  const _ModoToggle({required this.usaPrecioDirecto, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Opcion(
          label: '% Margen',
          activo: !usaPrecioDirecto,
          onTap: () => onChanged(false),
        ),
        const SizedBox(width: 6),
        _Opcion(
          label: 'S/ Precio fijo',
          activo: usaPrecioDirecto,
          onTap: () => onChanged(true),
          color: const Color(0xFF00E676),
        ),
      ],
    );
  }
}

class _Opcion extends StatelessWidget {
  final String label;
  final bool activo;
  final VoidCallback onTap;
  final Color color;

  const _Opcion({
    required this.label,
    required this.activo,
    required this.onTap,
    this.color = const Color(0xFFFFAB00),
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: activo ? color.withOpacity(0.15) : const Color(0xFF1A1A1A),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: activo ? color : const Color(0xFF424242)),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: activo ? color : const Color(0xFF9E9E9E),
            fontSize: 12,
            fontWeight: activo ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// 🃏 TILE DE PRODUCTO EN LISTA ADMIN
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
class _ProductoTile extends StatelessWidget {
  final Producto producto;
  final VoidCallback onEditar;
  final VoidCallback onEliminar;
  final VoidCallback onImagen;

  const _ProductoTile({
    required this.producto,
    required this.onEditar,
    required this.onEliminar,
    required this.onImagen,
  });

  @override
  Widget build(BuildContext context) {
    final p = producto;
    return Card(
      color: const Color(0xFF1A1A1A),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: 52,
            height: 52,
            child: ImagenProducto(producto: p),
          ),
        ),
        title: Text(
          p.nombreDisplay,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFFEEEEEE),
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              [
                if (p.categoria.isNotEmpty) p.categoria,
                if (p.presentacion.isNotEmpty) p.presentacion,
              ].join(' · '),
              style: const TextStyle(color: Color(0xFF00E676), fontSize: 11),
            ),
            Text(
              'Stock: ${p.stockLegible}  |  '
              'Costo/und: S/${p.precioCompraUnidad.toStringAsFixed(3)}',
              style: const TextStyle(color: Color(0xFF9E9E9E), fontSize: 12),
            ),
            Wrap(
              spacing: 6,
              children: p.niveles
                  .map(
                    (n) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF242424),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        '${n.nombre}: S/${n.precioVenta.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: Color(0xFF9E9E9E),
                          fontSize: 10,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.image_outlined, color: Color(0xFF00E676)),
              onPressed: onImagen,
            ),
            IconButton(
              icon: const Icon(Icons.edit, color: Color(0xFF40C4FF)),
              onPressed: onEditar,
            ),
            IconButton(
              icon: const Icon(Icons.delete, color: Color(0xFFFF5252)),
              onPressed: onEliminar,
            ),
          ],
        ),
      ),
    );
  }
}
