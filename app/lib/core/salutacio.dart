/// Salutació segons l'hora local: abans de les 14, bon dia.
String salutacio(DateTime ara) => ara.hour < 14 ? 'Bon dia' : 'Bona tarda';
