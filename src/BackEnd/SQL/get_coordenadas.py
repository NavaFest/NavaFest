import time
from geopy.geocoders import Nominatim

# Los 271 municipios extraídos de tu base de datos que tienen las coordenadas en 'null'
municipios_a_actualizar = [
    'Abaurrea Baja/Abaurrepea', 'Abaurrea Alta/Abaurregaina', 'Aberin', 'Ablitas', 'Adiós', 'Aguilar de Codés', 'Aibar/Oibar', 'Allín/Allin', 'Allo', 'Alsasua/Altsasu', 'Améscoa Baja', 'Ancín/Antzin', 'Andosilla', 'Anue', 'Añorbe', 'Aoiz/Agoitz', 'Araitz', 'Arakil', 'Aranarache/Aranaratxe', 'Aranguren', 'Arano', 'Arantza', 'Aras', 'Arbizu', 'Arce/Artzi', 'Los Arcos', 'Arellano', 'Areso', 'Arguedas', 'Aria', 'Aribe', 'Armañanzas', 'Arróniz', 'Arruazu', 'Artajona', 'Artazu', 'Atez/Atetz', 'Ayegui/Aiegi', 'Azagra', 'Azuelo', 'Bakaiku', 'Barásoain', 'Barbarin', 'Bargota', 'Barillas', 'Basaburua', 'Baztan', 'Beintza-Labaien', 'Beire', 'Belascoáin', 'Bera', 'Berbinzana', 'Beriáin', 'Berrioplano/Berriobeiti', 'Bertizarana', 'Betelu', 'Bidaurreta', 'Biurrun-Olcoz', 'Buñuel', 'Burguete/Auritz', 'Burgui/Burgi', 'El Busto', 'Cabanillas', 'Cabredo', 'Cadreita', 'Caparroso', 'Cárcar', 'Carcastillo', 'Cáseda/Kaseda', 'Castillonuevo/Gazteluberri', 'Cirauqui/Zirauki', 'Ciriza/Ziritza', 'Cizur', 'Corella', 'Cortes', 'Desojo', 'Dicastillo', 'Donamaria', 'Santesteban/Doneztebe', 'Echarri', 'Valle de Egüés/Eguesibar', 'Elgorriaga', 'Enériz/Eneritz', 'Eratsun', 'Ergoiena', 'Erro', 'Eslava', 'Esparza de Salazar/Espartza Zaraitzu', 'Espronceda', 'Esteribar', 'Etayo', 'Etxalar', 'Etxarri Aranatz', 'Etxauri', 'Eulate', 'Ezcabarte', 'Ezcároz/Ezkaroze', 'Ezkurra', 'Ezprogui', 'Falces', 'Fitero', 'Fontellas', 'Funes', 'Fustiñana', 'Galar', 'Gallipienzo/Galipentzu', 'Gallués/Galoze', 'Garayoa/Garaioa', 'Garde', 'Garínoain', 'Garralda', 'Genevilla', 'Goizueta', 'Goñi', 'Güesa/Gorza', 'Guesálaz/Gesalatz', 'Guirguillano', 'Hiriberri/Villanueva de Aezkoa', 'Huarte/Uharte', 'Ibargoiti', 'Igantzi', 'Igúzquiza', 'Imotz', 'Irañeta', 'Irurtzun', 'Isaba/Izaba', 'Ituren', 'Iturmendi', 'Iza/Itza', 'Izagaondoa', 'Izalzu/Itzaltzu', 'Jaurrieta', 'Javier', 'Juslapeña', 'Lakuntza', 'Lana', 'Lantz', 'Lapoblación', 'Larraga', 'Larraona', 'Larraun', 'Lazagurría', 'Leache/Leatxe', 'Legarda', 'Legaria', 'Leitza', 'Lekunberri', 'Leoz/Leotz', 'Lerga', 'Lerín', 'Lesaka', 'Lezaun', 'Lizoáin-Arriasgoiti', 'Lónguida/Longida', 'Lumbier', 'Luquin', 'Luzaide/Valcarlos', 'Mañeru', 'Marañón', 'Marcilla', 'Mélida', 'Mendavia', 'Mendaza', 'Mendigorria', 'Metauten', 'Milagro', 'Mirafuentes', 'Miranda de Arga', 'Monreal/Elo', 'Monteagudo', 'Morentin', 'Mues', 'Murchante', 'Murieta', 'Murillo el Cuende', 'Murillo el Fruto', 'Muruzábal', 'Navascués/Nabaskoze', 'Nazar', 'Noáin (Valle de Elorz)/Noain (Elortzibar)', 'Obanos', 'Ochagavía/Otsagabia', 'Oco', 'Odieta', 'Oitz', 'Olaibar', 'Olazti/Olazagutía', 'Olejua', 'Olite/Erriberri', 'Olóriz/Oloritz', 'Olza/Oltza', 'Ollo', 'Orbaizeta', 'Orbara', 'Orísoain', 'Orcoyen/Orkoien', 'Oronz/Orontze', 'Oroz-Betelu/Orotz-Betelu', 'Oteiza', 'Peralta/Azkoien', 'Petilla de Aragón', 'Piedramillera', 'Pitillas', 'Puente la Reina/Gares', 'Pueyo', 'Ribaforada', 'Romanzado', 'Roncal/Erronkari', 'Roncesvalles/Orreaga', 'Sada', 'Saldías', 'Salinas de Oro/Jaitz', 'San Adrián', 'San Martín de Unx', 'Sangüesa/Zangoza', 'Sansol', 'Santacara', 'Sarriés/Sartze', 'Sartaguda', 'Sesma', 'Sorlada', 'Sunbilla', 'Tiebas-Muruarte de Reta', 'Tirapu', 'Torralba del Río', 'Torres del Río', 'Tulebras', 'Ucar', 'Uharte Arakil', 'Ujué/Uxue', 'Ultzama', 'Unciti', 'Unzué/Untzue', 'Urdazubi/Urdax', 'Urdiain', 'Urraul Alto', 'Urraul Bajo', 'Urroz-Villa', 'Urroz', 'Urzainqui/Urzainki', 'Uterga', 'Uztárroz/Uztarroze', 'Val de San Martín', 'Valle de Yerri/Deierri', 'Valtierra', 'Viana', 'Vidángoz/Bidankoze', 'Villafranca', 'Villamayor de Monjardín', 'Villatuerta', 'Yanci/Igantzi', 'Zabalza/Zabaltza', 'Ziordia', 'Zubieta', 'Zugarramurdi', 'Zúñiga', 'Aspurz/Aizpurgi', 'Uscarrés/Uskartze', 'Iciz/Izize', 'Izal/Itzalle', 'Igal/Igari', 'Ibilcieta/Ibiltzieta', 'Bigüézal/Biotzari', 'Villanueva de Aézcoa/Hiriberri', 'Espinal/Aurizberri', 'Mezquíriz/Mezkiritz', 'Zubiri', 'Domeño', 'Napal'
]

def generar_sql_coordenadas():
    print(f"Iniciando geocodificación para {len(municipios_a_actualizar)} municipios (tardará unos 6 minutos)...")
    geolocator = Nominatim(user_agent="navafest_app_geocoder_v2")
    
    comandos_sql = []
    exitos = 0
    errores = 0
    cont = 1

    for municipio in municipios_a_actualizar:
        nombre_busqueda = municipio.split('/')[0].strip()
        
        try:
            query_exacta = {
                'city': nombre_busqueda,
                'state': 'Navarra',
                'country': 'España'
            }
            
            resultados = geolocator.geocode(query_exacta, exactly_one=False, timeout=10)
            location = None
            
            if resultados:
                for res in resultados:
                    if res.raw.get('osm_type') == 'node' and res.raw.get('class') == 'place':
                        location = res
                        break
                
                if not location:
                    for res in resultados:
                         if res.raw.get('osm_type') == 'node':
                             location = res
                             break
                             
                if not location:
                     location = resultados[0]

            if location:
                lat = location.latitude
                lon = location.longitude
                tipo = location.raw.get('osm_type', 'desconocido')
                clase = location.raw.get('class', 'desconocido')
                
                print(f" {cont}📍 Encontrado: {municipio} -> Lat: {lat}, Lon: {lon} (OSM: {tipo}/{clase})")
                
                nombre_sql = municipio.replace("'", "''")
                
                # ¡AQUÍ ESTÁ EL ARREGLO! (Se han añadido las comillas simples '{lat}' y '{lon}')
                sentencia = f"UPDATE public.municipios SET latitud = '{lat}', longitud = '{lon}' WHERE nombre_municipio = '{nombre_sql}';"
                
                comandos_sql.append(sentencia)
                exitos += 1
            else:
                print(f"⚠️ No encontrado: {municipio}")
                errores += 1
                
        except Exception as e:
            print(f"❌ Error con {municipio}: {e}")
            errores += 1

        cont += 1
        time.sleep(1.2) # Pausa obligatoria de OpenStreetMap

    with open("actualizar_coordenadas.sql", "w", encoding="utf-8") as f:
        f.write("-- Script de actualización masiva de coordenadas de Navarra\n")
        f.write("\n".join(comandos_sql))

    print(f"\n✅ Terminado. Éxitos: {exitos}, Errores: {errores}")
    print("Se ha creado el archivo 'actualizar_coordenadas.sql' en tu carpeta.")

if __name__ == "__main__":
    generar_sql_coordenadas()