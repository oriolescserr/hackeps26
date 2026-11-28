import 'dart:convert';
import 'dart:io';

/// Llegeix un fitxer de la carpeta contracte/ del repositori (els tests s'executen des d'app/).
Map<String, dynamic> llegeixContracte(String nom) =>
    jsonDecode(File('../contracte/$nom').readAsStringSync())
        as Map<String, dynamic>;
