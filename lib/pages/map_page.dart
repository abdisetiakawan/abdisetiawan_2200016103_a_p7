import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../models/location_model.dart';
import '../services/api_service.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final ApiService _apiService = ApiService();
  final MapController _mapController = MapController();

  final LatLng _initialCenter = const LatLng(-7.2575, 112.7521);
  final List<Color> _markerGradient = const [
    Color(0xFFFF7A00),
    Color(0xFFFFA726),
  ];

  List<LocationModel> _locations = [];
  bool _isLoading = false;
  bool _selectingOnMap = false;
  LatLng? _selectedPosition;

  @override
  void initState() {
    super.initState();
    _fetchLocations();
  }

  LatLng get _mapCenter {
    try {
      return _mapController.camera.center;
    } catch (_) {
      return _initialCenter;
    }
  }

  Future<void> _fetchLocations() async {
    setState(() {
      _isLoading = true;
    });
    try {
      final locations = await _apiService.getLocations();
      if (!mounted) return;
      setState(() {
        _locations = locations;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showAddOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 60,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                const Text(
                  'Tambahkan titik kuliner',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Pakai GPS atau pilih manual di peta.',
                  style: TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFFFE0B2),
                    child: Icon(Icons.my_location, color: Colors.deepOrange),
                  ),
                  title: const Text('Gunakan GPS'),
                  subtitle: const Text(
                    'Titikkan lokasi kuliner sesuai posisi Anda',
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _selectCurrentLocation();
                  },
                ),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFFFE0B2),
                    child: Icon(Icons.map, color: Colors.deepOrange),
                  ),
                  title: const Text('Pilih di Peta'),
                  subtitle: const Text('Geser pin ke lokasi yang diinginkan'),
                  onTap: () {
                    Navigator.pop(context);
                    _startMapSelection();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _selectCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aktifkan layanan lokasi terlebih dahulu.'),
        ),
      );
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Izin lokasi dibutuhkan untuk fitur ini.'),
        ),
      );
      return;
    }

    final position = await Geolocator.getCurrentPosition();
    final latLng = LatLng(position.latitude, position.longitude);
    if (!mounted) return;

    setState(() {
      _selectingOnMap = false;
      _selectedPosition = latLng;
    });
    _mapController.move(latLng, 16);
    _openLocationForm(latLng);
  }

  void _startMapSelection() {
    setState(() {
      _selectingOnMap = true;
      _selectedPosition = _mapCenter;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Ketuk peta untuk memindahkan pin, lalu konfirmasi.'),
      ),
    );
  }

  Future<void> _confirmSelectedPoint() async {
    if (_selectedPosition == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih titik di peta terlebih dahulu.')),
      );
      return;
    }
    await _openLocationForm(_selectedPosition!);
  }

  Future<void> _openLocationForm(LatLng position) async {
    final nameController = TextEditingController();
    final descController = TextEditingController();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 60,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const Text(
                'Detail Rekomendasi',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              const SizedBox(height: 4),
              Text(
                'Lat: ${position.latitude.toStringAsFixed(5)}, '
                'Lng: ${position.longitude.toStringAsFixed(5)}',
                style: const TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Nama Tempat / Menu',
                  prefixIcon: Icon(Icons.fastfood),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descController,
                decoration: const InputDecoration(
                  labelText: 'Catatan singkat (opsional)',
                  prefixIcon: Icon(Icons.notes),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.bookmark_add_outlined),
                  label: const Text('Simpan Rekomendasi'),
                  onPressed: () {
                    final name = nameController.text.trim();
                    if (name.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Nama tempat wajib diisi.'),
                        ),
                      );
                      return;
                    }
                    Navigator.pop(context);
                    _submitLocation(
                      position: position,
                      name: name,
                      description: descController.text.trim(),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _submitLocation({
    required LatLng position,
    required String name,
    required String description,
  }) async {
    setState(() {
      _isLoading = true;
    });

    final success = await _apiService.addLocation(
      LocationModel(
        id: '',
        name: name,
        description: description,
        latitude: position.latitude,
        longitude: position.longitude,
      ),
    );

    if (!mounted) return;
    setState(() {
      _selectingOnMap = false;
      _selectedPosition = null;
      _isLoading = false;
    });

    if (success) {
      await _fetchLocations();
      _mapController.move(position, 15.5);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Rekomendasi berhasil disimpan!')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menyimpan rekomendasi.')),
      );
    }
  }

  void _handleMapTap(TapPosition tapPosition, LatLng point) {
    if (_selectingOnMap) {
      setState(() {
        _selectedPosition = point;
      });
    }
  }

  Marker _buildLocationMarker(LocationModel loc) {
    return Marker(
      point: loc.latLng,
      width: 170,
      height: 90,
      alignment: Alignment.topCenter,
      child: _buildMarkerContent(loc.name, Icons.restaurant_menu),
    );
  }

  Marker _buildSelectingMarker(LatLng position) {
    return Marker(
      point: position,
      width: 150,
      height: 90,
      alignment: Alignment.topCenter,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildMarkerContent(
            'Titik Baru',
            Icons.push_pin,
            accent: Colors.white,
          ),
          const SizedBox(height: 6),
          const Icon(Icons.location_on, color: Colors.orange, size: 34),
        ],
      ),
    );
  }

  Widget _buildMarkerContent(String title, IconData icon, {Color? accent}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: _markerGradient),
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 8,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: (accent ?? Colors.white).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: accent ?? Colors.white, size: 18),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 120),
                child: Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: accent ?? Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Transform.rotate(
          angle: math.pi / 4,
          child: Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: _markerGradient.first,
              borderRadius: BorderRadius.circular(4),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 6,
                  offset: Offset(0, 3),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<Marker> get _markers {
    final markers = _locations.map(_buildLocationMarker).toList();
    if (_selectedPosition != null) {
      markers.add(_buildSelectingMarker(_selectedPosition!));
    }
    return markers;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('KulinerHunt'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchLocations,
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _initialCenter,
              initialZoom: 14,
              onTap: _handleMapTap,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.kuliner.app',
              ),
              MarkerLayer(markers: _markers),
            ],
          ),
          if (_selectingOnMap && _selectedPosition != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 90,
              child: Card(
                color: Colors.white,
                elevation: 6,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: const [
                          CircleAvatar(
                            backgroundColor: Color(0xFFFFE0B2),
                            child: Icon(Icons.place, color: Colors.deepOrange),
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Pin Point Aktif: ketuk peta untuk memindahkan pin, lalu konfirmasi.',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                setState(() {
                                  _selectingOnMap = false;
                                  _selectedPosition = null;
                                });
                              },
                              icon: const Icon(Icons.close),
                              label: const Text('Batal'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.orange,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: _confirmSelectedPoint,
                              icon: const Icon(Icons.check),
                              label: const Text('Konfirmasi'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (_isLoading)
            const Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: LinearProgressIndicator(minHeight: 3),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddOptions,
        label: const Text('Tambah Lokasi'),
        icon: const Icon(Icons.add_location_alt),
      ),
    );
  }
}
