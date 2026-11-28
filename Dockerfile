FROM dart:stable AS build

WORKDIR /app
COPY pubspec.* ./
RUN dart pub get

COPY . .
RUN dart compile exe bin/ikea_spareparts.dart -o bin/ikea_spareparts

FROM scratch
COPY --from=build /runtime/ /
COPY --from=build /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/
COPY --from=build /app/bin/ikea_spareparts /app/bin/ikea_spareparts

ENTRYPOINT ["/app/bin/ikea_spareparts"]
