#!/usr/bin/env bash
# Installe Flutter (non fourni par l'image Vercel) puis compile l'app web.
# API_URL doit etre definie dans les variables d'environnement du projet
# Vercel (ex: https://marem-api.onrender.com).
set -e

git clone --depth 1 --branch stable https://github.com/flutter/flutter.git /tmp/flutter
export PATH="/tmp/flutter/bin:$PATH"

flutter config --enable-web
flutter pub get
flutter build web --release --dart-define=API_URL="${API_URL:-http://127.0.0.1:5001}"
