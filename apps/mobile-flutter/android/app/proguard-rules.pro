# Reglas locales de R8 para CoParenting MX.
# Se ignoran las reglas de consumidor de purchases-store-amazon porque inyectan
# `-dontoptimize` global y bloquean la optimización DEX exigida por Google Play.
# La app se distribuye únicamente por Google Play (no Amazon Appstore).
-dontwarn com.amazon.**
