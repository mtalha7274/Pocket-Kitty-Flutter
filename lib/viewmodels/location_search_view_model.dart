import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../core/constants/app_constants.dart';
import '../core/resources/data_state.dart';
import '../data/managers/local/local_storage.dart';
import '../data/repositories/remote/location/location_repository.dart';
import '../models/auth_models.dart';

class LocationSearchViewModel extends ChangeNotifier {
  final LocationRepository _locationRepository;
  final LocalStorageManager _localStorageManager;

  List<AppUserLocation> _filteredLocations = [];
  List<AppUserLocation> _recentSearches = [];
  bool _isLoading = false;
  bool _isSearching = false;
  String? _errorMessage;

  LocationSearchViewModel(
    this._locationRepository,
    this._localStorageManager,
  ) {
    _loadRecentSearches();
  }

  List<AppUserLocation> get filteredLocations => _filteredLocations;
  List<AppUserLocation> get recentSearches => _recentSearches;
  bool get isLoading => _isLoading;
  bool get isSearching => _isSearching;
  String? get errorMessage => _errorMessage;

  Future<void> searchLocations(String query) async {
    final searchQuery = query.trim();

    if (searchQuery.isEmpty) {
      _isSearching = false;
      _filteredLocations = [];
      notifyListeners();
      return;
    }

    _isSearching = true;
    _errorMessage = null;
    notifyListeners();

    final result = await _locationRepository.searchLocations(
      query: searchQuery,
      limit: 50,
    );

    if (result is DataSuccess) {
      _filteredLocations = result.data ?? [];
    } else if (result is DataFailed) {
      _errorMessage = result.error;
      _filteredLocations = [];
    }

    notifyListeners();
  }

  void _loadRecentSearches() {
    final stored = _localStorageManager.getString(
      key: AppConstants.recentLocationSearches,
    );
    if (stored != null) {
      try {
        final List<dynamic> jsonList = jsonDecode(stored);
        _recentSearches = jsonList
            .map((json) =>
                AppUserLocation.fromStorageJson(json as Map<String, dynamic>))
            .toList();
        notifyListeners();
      } catch (e) {
        _recentSearches = [];
      }
    }
  }

  Future<void> _saveRecentSearches() async {
    final jsonList = _recentSearches.map((loc) => loc.toJson()).toList();
    await _localStorageManager.setString(
      key: AppConstants.recentLocationSearches,
      value: jsonEncode(jsonList),
    );
  }

  Future<void> addToRecentSearches(AppUserLocation location) async {
    if (!_recentSearches.any((loc) => loc.id == location.id)) {
      _recentSearches.insert(0, location);
      if (_recentSearches.length > 5) {
        _recentSearches.removeLast();
      }
      await _saveRecentSearches();
      notifyListeners();
    }
  }

  Future<void> removeRecentSearch(AppUserLocation location) async {
    _recentSearches.remove(location);
    await _saveRecentSearches();
    notifyListeners();
  }

  void clearSearch() {
    _isSearching = false;
    _filteredLocations = [];
    notifyListeners();
  }
}
