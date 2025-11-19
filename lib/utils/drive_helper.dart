// Este archivo contiene funciones de utilidad que pueden ser usadas en toda la app.

String convertirEnlaceDriveADirecto(String enlaceDrive) {
  // Busca el ID del archivo en la URL de Google Drive
  final regExp = RegExp(r'/d/([a-zA-Z0-9-_]+)');
  final match = regExp.firstMatch(enlaceDrive);
  
  if (match != null && match.groupCount >= 1) {
    final id = match.group(1);
    // Construye la URL de visualización directa
    return 'https://drive.google.com/uc?export=view&id=$id';
  } else {
    // Si no es un enlace de Drive válido, lo devuelve como está
    return enlaceDrive;
  }
}
