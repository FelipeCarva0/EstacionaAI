import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gmaps;
import 'package:geolocator/geolocator.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' as latlng;
import 'dart:ui' as ui;
import 'package:estacionaai/core/constants/colors/app_colors.dart';

class MapControllerCustom {
  Function(gmaps.LatLng)? onAddMarker;
  gmaps.BitmapDescriptor? pIcon;

  void addMarker(gmaps.LatLng pos) {
    onAddMarker?.call(pos);
  }
}

class MarkerService {
  static Set<gmaps.Marker> addMarker(
    Set<gmaps.Marker> markers,
    gmaps.LatLng pos, {
    String titulo = "Local",
    String? detalhes,
    gmaps.BitmapDescriptor? icon,
  }) {
    final novoMarker = gmaps.Marker(
      markerId: gmaps.MarkerId("${pos.latitude}_${pos.longitude}"),
      position: pos,
      infoWindow: gmaps.InfoWindow(
        title: titulo,
        snippet: detalhes,
      ),
      icon: icon ?? gmaps.BitmapDescriptor.defaultMarker,
    );

    return {...markers, novoMarker};
  }
}

/*Future<gmaps.BitmapDescriptor> createPMarker() async {
  const double size = 100.0;
  
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);

  final textPainter = TextPainter(
    text: const TextSpan(
      text: "P",
      style: TextStyle(
        fontSize: 100, 
        color: AppColors.darkPrimary,
        fontWeight: FontWeight.bold, // Negrito
        fontFamily: 'Roboto', 
      ),
    ),
    textDirection: TextDirection.ltr,
  );

  textPainter.layout();

  final xOffset = (size - textPainter.width) / 2;
  final yOffset = (size - textPainter.height) / 2;

  textPainter.paint(canvas, Offset(xOffset, yOffset));

  final picture = recorder.endRecording();
  final img = await picture.toImage(size.toInt(), size.toInt());
  final bytes = await img.toByteData(format: ui.ImageByteFormat.png);

  return gmaps.BitmapDescriptor.fromBytes(bytes!.buffer.asUint8List());
}*/

Future<gmaps.BitmapDescriptor> createPMarker() async {
  const double size = 100.0;

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);

  final textPainter = TextPainter(
    text: const TextSpan(
      text: "P",
      style: TextStyle(
        fontSize: 80,
        fontWeight: FontWeight.bold,
        color: Color(0xFF000000),
      ),
    ),
    textDirection: TextDirection.ltr,
  );

  textPainter.layout();

  final offset = Offset(
    (size - textPainter.width) / 2,
    (size - textPainter.height) / 2,
  );

  textPainter.paint(canvas, offset);

  final picture = recorder.endRecording();

  final img = await picture.toImage(size.toInt(), size.toInt());
  final byteData = await img.toByteData(format: ui.ImageByteFormat.png);

  if (byteData == null) {
    throw Exception("Erro ao gerar ícone do marcador");
  }

  return gmaps.BitmapDescriptor.fromBytes(byteData.buffer.asUint8List());
}