// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;

String? readSessionToken(String key) {
  try {
    return html.window.sessionStorage[key];
  } catch (_) {
    return null;
  }
}

void writeSessionToken(String key, String value) {
  try {
    html.window.sessionStorage[key] = value;
  } catch (_) {}
}

void clearSessionToken(String key) {
  try {
    html.window.sessionStorage.remove(key);
  } catch (_) {}
}
