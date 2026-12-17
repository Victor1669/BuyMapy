FROM ghcr.io/cirruslabs/flutter:stable AS build

WORKDIR /app
RUN git -C /sdks/flutter fetch --tags && git -C /sdks/flutter checkout 3.47.0
COPY pubspec.* ./
RUN flutter pub get
COPY . .
RUN flutter build web --release

FROM nginx:alpine-slim
COPY --from=build /app/build/web /usr/share/nginx/html
EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]