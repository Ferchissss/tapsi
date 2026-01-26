import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:tapsi/core/constants/colors.dart';
import 'package:tapsi/data/models/location_model.dart';

class OpenStreetMap extends StatefulWidget {
  final LatLng center;
  final double zoom;
  final LocationModel? currentLocation;
  final LocationModel? selectedLocation;
  final List<Marker>? additionalMarkers;
  final Function(LatLng, double)? onMapMoved;
  final Function(LatLng)? onTap;
  final bool interactive;

  const OpenStreetMap({
    super.key,
    required this.center,
    this.zoom = 15.0,
    this.currentLocation,
    this.selectedLocation,
    this.additionalMarkers,
    this.onMapMoved,
    this.onTap,
    this.interactive = true,
  });

  @override
  State<OpenStreetMap> createState() => _OpenStreetMapState();
}

class _OpenStreetMapState extends State<OpenStreetMap> {
  late MapController _mapController;
  final List<Marker> _markers = [];

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _updateMarkers();
  }

  @override
  void didUpdateWidget(covariant OpenStreetMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    
    if (oldWidget.center != widget.center || 
        oldWidget.zoom != widget.zoom) {
      _mapController.move(widget.center, widget.zoom);
    }
    
    if (oldWidget.currentLocation != widget.currentLocation ||
        oldWidget.selectedLocation != widget.selectedLocation) {
      _updateMarkers();
    }
  }

  void _updateMarkers() {
    _markers.clear();
    
    // Marcador de ubicación actual
    if (widget.currentLocation != null) {
      _markers.add(
        Marker(
          point: LatLng(
            widget.currentLocation!.latitude,
            widget.currentLocation!.longitude,
          ),
          width: 40,
          height: 40,
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white,
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 4,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: const Icon(
              Icons.location_on,
              color: Colors.white,
              size: 24,
            ),
          ),
        ),
      );
    }
    
    // Marcador de ubicación seleccionada
    if (widget.selectedLocation != null) {
      _markers.add(
        Marker(
          point: LatLng(
            widget.selectedLocation!.latitude,
            widget.selectedLocation!.longitude,
          ),
          width: 40,
          height: 40,
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.accent,
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white,
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 4,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: const Icon(
              Icons.location_pin,
              color: Colors.white,
              size: 24,
            ),
          ),
        ),
      );
    }
    
    // Marcadores adicionales
    if (widget.additionalMarkers != null) {
      _markers.addAll(widget.additionalMarkers!);
    }
    
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        center: widget.center,
        zoom: widget.zoom,
        interactiveFlags: widget.interactive
            ? InteractiveFlag.all & ~InteractiveFlag.rotate
            : InteractiveFlag.none,
        onMapEvent: (mapEvent) {
          if (mapEvent is MapEventMove && widget.onMapMoved != null) {
            // Usa el mapController para obtener la posición actual
            final center = _mapController.center;
            final zoom = _mapController.zoom;
            widget.onMapMoved!(center, zoom);
          }
        },
        onTap: (tapPosition, point) {
          widget.onTap?.call(point);
        },
      ),
      children: [
        // Capa de teselas (tiles)
        TileLayer(
          urlTemplate: isDark
              ? 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png'
              : 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
          subdomains: const ['a', 'b', 'c'],
          userAgentPackageName: 'com.example.tapsi',
          maxZoom: 19,
          minZoom: 3,
        ),
        
        // Capa de marcadores
        MarkerLayer(markers: _markers),
        
        // Capa de círculo para ubicación actual
        if (widget.currentLocation != null)
          CircleLayer(
            circles: [
              CircleMarker(
                point: LatLng(
                  widget.currentLocation!.latitude,
                  widget.currentLocation!.longitude,
                ),
                color: AppColors.primary.withOpacity(0.2),
                borderColor: AppColors.primary.withOpacity(0.5),
                borderStrokeWidth: 2,
                radius: 20,
              ),
            ],
          ),
      ],
    );
  }
}