import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_google_places_sdk/flutter_google_places_sdk.dart'
    as places;
import 'package:google_maps_flutter/google_maps_flutter.dart' as maps;

const _placesApiKey = String.fromEnvironment('GOOGLE_PLACES_API_KEY');

void main() {
  runApp(const RotaLeveApp());
}

class RotaLeveApp extends StatelessWidget {
  const RotaLeveApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rota Leve',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF16845B)),
        useMaterial3: true,
      ),
      home: const AddressMapPage(),
    );
  }
}

class AddressMapPage extends StatefulWidget {
  const AddressMapPage({super.key});

  @override
  State<AddressMapPage> createState() => _AddressMapPageState();
}

class _AddressMapPageState extends State<AddressMapPage> {
  final _searchController = TextEditingController();
  final _places = _placesApiKey.isEmpty
      ? null
      : places.FlutterGooglePlacesSdk(_placesApiKey, useNewApi: true);

  maps.GoogleMapController? _mapController;
  Timer? _debounce;
  List<places.AutocompletePrediction> _predictions = [];
  maps.LatLng? _selectedLocation;
  String? _selectedTitle;
  String? _errorMessage;
  int _requestId = 0;
  bool _isSearching = false;
  bool _isSelecting = false;

  Set<maps.Marker> get _markers {
    final location = _selectedLocation;
    if (location == null) return {};

    return {
      maps.Marker(
        markerId: const maps.MarkerId('selected-address'),
        position: location,
        infoWindow: maps.InfoWindow(title: _selectedTitle),
      ),
    };
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onQueryChanged(String query) {
    _debounce?.cancel();
    final requestId = ++_requestId;
    setState(() {
      _predictions = [];
      _errorMessage = null;
      _isSearching = false;
      _isSelecting = false;
    });

    final normalizedQuery = query.trim();
    if (_places == null || normalizedQuery.length < 3) return;

    _debounce = Timer(
      const Duration(milliseconds: 350),
      () => _loadPredictions(normalizedQuery, requestId),
    );
  }

  Future<void> _loadPredictions(String query, int requestId) async {
    final placesClient = _places;
    if (placesClient == null) return;

    setState(() => _isSearching = true);
    try {
      final response = await placesClient.findAutocompletePredictions(query);
      if (!mounted || requestId != _requestId) return;
      setState(() => _predictions = response.predictions);
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _errorMessage = 'Não foi possível pesquisar endereços: $error';
      });
    } finally {
      if (mounted && requestId == _requestId) {
        setState(() => _isSearching = false);
      }
    }
  }

  Future<void> _selectPrediction(
    places.AutocompletePrediction prediction,
  ) async {
    final placesClient = _places;
    if (placesClient == null) return;

    final requestId = ++_requestId;
    setState(() {
      _isSelecting = true;
      _predictions = [];
      _errorMessage = null;
    });

    try {
      final response = await placesClient.fetchPlace(
        prediction.placeId,
        fields: const [
          places.PlaceField.Location,
          places.PlaceField.Name,
          places.PlaceField.Address,
        ],
      );
      if (!mounted || requestId != _requestId) return;

      final place = response.place;
      final coordinates = place?.latLng;
      if (coordinates == null) {
        throw StateError('O Google não retornou as coordenadas deste local.');
      }

      final location = maps.LatLng(coordinates.lat, coordinates.lng);
      final title = place?.name ?? prediction.primaryText;
      setState(() {
        _selectedLocation = location;
        _selectedTitle = title;
        _searchController.text = place?.address ?? prediction.fullText;
        _isSelecting = false;
      });
      await _mapController?.animateCamera(
        maps.CameraUpdate.newCameraPosition(
          maps.CameraPosition(target: location, zoom: 16),
        ),
      );
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _errorMessage = 'Não foi possível abrir esse endereço: $error';
        _isSelecting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: maps.GoogleMap(
              initialCameraPosition: const maps.CameraPosition(
                target: maps.LatLng(0, 0),
                zoom: 2,
              ),
              markers: _markers,
              myLocationButtonEnabled: false,
              onMapCreated: (controller) {
                _mapController = controller;
                final location = _selectedLocation;
                if (location != null) {
                  controller.animateCamera(
                    maps.CameraUpdate.newLatLngZoom(location, 16),
                  );
                }
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Align(
                alignment: Alignment.topCenter,
                child: _buildSearchPanel(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchPanel(BuildContext context) {
    return Material(
      elevation: 8,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Icon(Icons.search),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: _onQueryChanged,
                      textInputAction: TextInputAction.search,
                      decoration: const InputDecoration(
                        hintText: 'Pesquise um endereço em qualquer lugar',
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  if (_searchController.text.isNotEmpty)
                    IconButton(
                      tooltip: 'Limpar pesquisa',
                      onPressed: () {
                        _searchController.clear();
                        _onQueryChanged('');
                      },
                      icon: const Icon(Icons.close),
                    ),
                ],
              ),
            ),
            if (_isSearching || _isSelecting)
              const LinearProgressIndicator(minHeight: 2),
            if (_places == null)
              const _Message(
                text:
                    'Configure GOOGLE_PLACES_API_KEY e as chaves nativas do '
                    'Google Maps. Veja as instruções no README.',
              ),
            if (_errorMessage case final message?)
              _Message(text: message, isError: true),
            if (_predictions.isNotEmpty) ...[
              const Divider(height: 1),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 320),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _predictions.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final prediction = _predictions[index];
                    return ListTile(
                      leading: const Icon(Icons.location_on_outlined),
                      title: Text(prediction.primaryText),
                      subtitle: prediction.secondaryText.isEmpty
                          ? null
                          : Text(prediction.secondaryText),
                      onTap: () => _selectPrediction(prediction),
                    );
                  },
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(12, 8, 12, 10),
                child: Image(
                  image: places.FlutterGooglePlacesSdk
                      .ASSET_POWERED_BY_GOOGLE_ON_WHITE,
                  height: 16,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.isError = false});

  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Text(
        text,
        style: TextStyle(
          color: isError
              ? Theme.of(context).colorScheme.error
              : Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
