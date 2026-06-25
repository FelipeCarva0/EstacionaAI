import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gmaps;
import 'package:geolocator/geolocator.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' as latlng;
import 'package:estacionaai/features/client/presentation/widgets/home_page_reservation.dart';
import 'package:estacionaai/features/client/presentation/widgets/map_controller_custom.dart';
import 'package:estacionaai/shared/models/estacionamento.dart';

class MapScreen extends StatefulWidget {
  final Function(latlng.LatLng) onLocationChanged;
  final List<Estacionamento> estacionamentos;
  final MapControllerCustom? controller;

  const MapScreen({
    super.key,
    required this.onLocationChanged,
    required this.estacionamentos,
    this.controller,
  });

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  latlng.LatLng? _currentPosition;
  bool hasApiKey = true;
  gmaps.BitmapDescriptor? pIcon;
  Set<gmaps.Marker> markers = {};
  gmaps.BitmapDescriptor? _parkingIcon;

  @override
  void initState() {
    super.initState();

    _getCurrentLocation();

    Future.delayed(Duration(seconds: 5), () {
      if (!mounted) return;
    });
  }

  @override
  void didUpdateWidget(covariant MapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.estacionamentos != widget.estacionamentos &&
        _currentPosition != null) {
      _loadParkingIcon();
    }
  }

  Future<void> _loadParkingIcon() async {
    _parkingIcon = await createPMarker();
    //_parkingIcon = gmaps.BitmapDescriptor.defaultMarker;

    if (_currentPosition == null) return;

    setState(() {
      markers = widget.estacionamentos.map((e) {
        final distanciaKm = calcularDistanciaKm(
          currentPosition: _currentPosition!,
          lat: e.latitude,
          lng: e.longitude,
        );

        return gmaps.Marker(
          markerId: gmaps.MarkerId(e.nome),
          position: gmaps.LatLng(e.latitude, e.longitude),
          infoWindow: gmaps.InfoWindow(
            title: e.nome,
            snippet: distanciaKm != null
                ? "R\$ ${e.preco.toStringAsFixed(2)} • ${distanciaKm.toStringAsFixed(2)} km de você"
                : "R\$ ${e.preco} • Calculando distância...",
          ),
          icon: _parkingIcon!,
        );
      }).toSet();
    });
  }

  Future<void> _getCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }
    if (permission == LocationPermission.deniedForever) return;

    try {
      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      final novaPosicao = latlng.LatLng(position.latitude, position.longitude);

      if (!mounted) return;

      setState(() {
        _currentPosition = novaPosicao;
      });

      if (!mounted) return;

      widget.onLocationChanged(novaPosicao);
      _loadParkingIcon();
    } catch (e) {
      debugPrint("Erro ao pegar localização: $e");
    }
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error, color: Colors.red, size: 50),
          SizedBox(height: 10),
          Text("Erro ao carregar o mapa", style: TextStyle(fontSize: 18)),
          SizedBox(height: 10),
          Text(
            "Verifique sua conexão com a internet.",
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_currentPosition == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return SizedBox.expand(child: kIsWeb ? _buildWebMap() : _buildMobileMap());
  }

  //WEB -> OpenStreetMap
  Widget _buildWebMap() {
    if (_currentPosition == null) {
      return Center(child: CircularProgressIndicator());
    }
    return FlutterMap(
      options: MapOptions(
        initialCenter: latlng.LatLng(
          _currentPosition!.latitude,
          _currentPosition!.longitude,
        ),
        initialZoom: 16,
      ),
      children: [
        TileLayer(
          urlTemplate: "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
        ),
      ],
    );
  }

  //MOBILE -> Google Maps
  Widget _buildMobileMap() {
    if (!hasApiKey) {
      return _buildErrorWidget();
    }

    if (_currentPosition == null) {
      return Center(child: CircularProgressIndicator());
    }

    return gmaps.GoogleMap(
      padding: EdgeInsets.only(bottom: 300), //TEMPORARIAMENTE
      initialCameraPosition: gmaps.CameraPosition(
        target: toGmaps(_currentPosition!),
        zoom: 16,
      ),
      markers: markers,
      myLocationEnabled: true,
      myLocationButtonEnabled: true,
      onMapCreated: (controller) {
      },
    );
  }
}

gmaps.LatLng toGmaps(latlng.LatLng p) {
  return gmaps.LatLng(p.latitude, p.longitude);
}
