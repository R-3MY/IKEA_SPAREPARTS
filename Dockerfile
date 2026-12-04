FROM dart:stable AS build

WORKDIR /app
COPY pubspec.* ./
RUN dart pub get

COPY . .
RUN dart compile exe bin/ikea_spareparts.dart -o bin/ikea_spareparts

FROM scratch
LABEL org.opencontainers.image.title="ikea-spareparts" \
      org.opencontainers.image.description="Lightweight Dart monitor for IKEA spare parts stock with Discord webhook notifications." \
      org.opencontainers.image.authors="R-3MY" \
      org.opencontainers.image.source="https://github.com/r-3my/IKEA_SPAREPARTS" \
      org.opencontainers.image.licenses="PolyForm-Noncommercial-1.0.0"

COPY --from=build /runtime/ /
COPY --from=build /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/
COPY --from=build /app/bin/ikea_spareparts /app/bin/ikea_spareparts

ENTRYPOINT ["/app/bin/ikea_spareparts"]
