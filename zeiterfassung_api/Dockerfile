# Verwende das offizielle .NET 9 SDK Image zum Bauen
FROM mcr.microsoft.com/dotnet/sdk:9.0 AS build
WORKDIR /src

# Kopiere csproj und restore Dependencies (für besseres Caching)
COPY ["ZeiterfassungApi.csproj", "./"]
RUN dotnet restore "ZeiterfassungApi.csproj"

# Kopiere den restlichen Source Code
COPY . .

# Baue die Anwendung
RUN dotnet build "ZeiterfassungApi.csproj" -c Release -o /app/build

# Publish
FROM build AS publish
RUN dotnet publish "ZeiterfassungApi.csproj" -c Release -o /app/publish /p:UseAppHost=false

# Verwende das Runtime Image
FROM mcr.microsoft.com/dotnet/aspnet:9.0 AS final
WORKDIR /app

# Installiere curl für Health Checks
RUN apt-get update && apt-get install -y curl && rm -rf /var/lib/apt/lists/*

# Kopiere die publizierten Dateien
COPY --from=publish /app/publish .

# Exponiere Port 5000
EXPOSE 5000

# Environment Variables
ENV ASPNETCORE_URLS=http://+:5000

# Starte die Anwendung
ENTRYPOINT ["dotnet", "ZeiterfassungApi.dll"]
