class_name BaseMundo
extends RefCounted

# Base inicial "mundo todo, enxuto" do Top Soccer (portada do Kotlin).
# Países e clubes reais (nomes são fatos); elencos gerados por seed em
# GeradorMundo — nenhum elenco real copiado de qualquer jogo.
# Arquivo gerado a partir de BaseMundo.kt; não editar à mão sem sincronizar.

const PAISES: Array = [
 {
  "id": "BRA",
  "nome": "Brasil",
  "continente": "América do Sul",
  "forca": 76,
  "pool": "pt",
  "clubes": [
   {
    "nome": "Flamengo",
    "ajuste": 5,
    "cor1": "#c8102e",
    "cor2": "#111111"
   },
   {
    "nome": "Palmeiras",
    "ajuste": 5,
    "cor1": "#046a38",
    "cor2": "#ffffff"
   },
   {
    "nome": "Corinthians",
    "ajuste": 3,
    "cor1": "#111111",
    "cor2": "#ffffff"
   },
   {
    "nome": "São Paulo",
    "ajuste": 3,
    "cor1": "#d71920",
    "cor2": "#111111"
   },
   {
    "nome": "Atlético Mineiro",
    "ajuste": 3,
    "cor1": "#111111",
    "cor2": "#ffffff"
   },
   {
    "nome": "Grêmio",
    "ajuste": 2,
    "cor1": "#0d80bf",
    "cor2": "#111111"
   },
   {
    "nome": "Internacional",
    "ajuste": 2,
    "cor1": "#e30613",
    "cor2": "#ffffff"
   },
   {
    "nome": "Botafogo",
    "ajuste": 3,
    "cor1": "#111111",
    "cor2": "#ffffff"
   }
  ]
 },
 {
  "id": "ARG",
  "nome": "Argentina",
  "continente": "América do Sul",
  "forca": 74,
  "pool": "es",
  "clubes": [
   {
    "nome": "River Plate",
    "ajuste": 5,
    "cor1": "#ffffff",
    "cor2": "#e30613"
   },
   {
    "nome": "Boca Juniors",
    "ajuste": 5,
    "cor1": "#003da5",
    "cor2": "#ffd200"
   },
   {
    "nome": "Racing",
    "ajuste": 2,
    "cor1": "#6cace4",
    "cor2": "#ffffff"
   },
   {
    "nome": "Independiente",
    "ajuste": 1,
    "cor1": "#e30613",
    "cor2": "#ffffff"
   },
   {
    "nome": "San Lorenzo",
    "ajuste": 0,
    "cor1": "#003da5",
    "cor2": "#e30613"
   }
  ]
 },
 {
  "id": "URU",
  "nome": "Uruguai",
  "continente": "América do Sul",
  "forca": 70,
  "pool": "es",
  "clubes": [
   {
    "nome": "Peñarol",
    "ajuste": 4,
    "cor1": "#ffd200",
    "cor2": "#111111"
   },
   {
    "nome": "Nacional",
    "ajuste": 4,
    "cor1": "#ffffff",
    "cor2": "#003da5"
   },
   {
    "nome": "Defensor Sporting",
    "ajuste": 0,
    "cor1": "#5b2d8e",
    "cor2": "#ffffff"
   }
  ]
 },
 {
  "id": "COL",
  "nome": "Colômbia",
  "continente": "América do Sul",
  "forca": 70,
  "pool": "es",
  "clubes": [
   {
    "nome": "Atlético Nacional",
    "ajuste": 4,
    "cor1": "#046a38",
    "cor2": "#ffffff"
   },
   {
    "nome": "Millonarios",
    "ajuste": 2,
    "cor1": "#003da5",
    "cor2": "#ffffff"
   },
   {
    "nome": "América de Cali",
    "ajuste": 1,
    "cor1": "#e30613",
    "cor2": "#ffffff"
   }
  ]
 },
 {
  "id": "CHI",
  "nome": "Chile",
  "continente": "América do Sul",
  "forca": 69,
  "pool": "es",
  "clubes": [
   {
    "nome": "Colo-Colo",
    "ajuste": 4,
    "cor1": "#ffffff",
    "cor2": "#111111"
   },
   {
    "nome": "Universidad de Chile",
    "ajuste": 3,
    "cor1": "#003da5",
    "cor2": "#e30613"
   },
   {
    "nome": "Universidad Católica",
    "ajuste": 2,
    "cor1": "#ffffff",
    "cor2": "#6cace4"
   }
  ]
 },
 {
  "id": "PER",
  "nome": "Peru",
  "continente": "América do Sul",
  "forca": 67,
  "pool": "es",
  "clubes": [
   {
    "nome": "Alianza Lima",
    "ajuste": 3,
    "cor1": "#003da5",
    "cor2": "#ffffff"
   },
   {
    "nome": "Universitario",
    "ajuste": 3,
    "cor1": "#f5e6c8",
    "cor2": "#7a1f1f"
   }
  ]
 },
 {
  "id": "PAR",
  "nome": "Paraguai",
  "continente": "América do Sul",
  "forca": 68,
  "pool": "es",
  "clubes": [
   {
    "nome": "Olimpia",
    "ajuste": 3,
    "cor1": "#ffffff",
    "cor2": "#111111"
   },
   {
    "nome": "Cerro Porteño",
    "ajuste": 3,
    "cor1": "#003da5",
    "cor2": "#e30613"
   }
  ]
 },
 {
  "id": "ECU",
  "nome": "Equador",
  "continente": "América do Sul",
  "forca": 69,
  "pool": "es",
  "clubes": [
   {
    "nome": "LDU Quito",
    "ajuste": 3,
    "cor1": "#ffffff",
    "cor2": "#003da5"
   },
   {
    "nome": "Barcelona de Guayaquil",
    "ajuste": 2,
    "cor1": "#ffd200",
    "cor2": "#111111"
   }
  ]
 },
 {
  "id": "MEX",
  "nome": "México",
  "continente": "América do Norte",
  "forca": 72,
  "pool": "es",
  "clubes": [
   {
    "nome": "América",
    "ajuste": 4,
    "cor1": "#ffd200",
    "cor2": "#003da5"
   },
   {
    "nome": "Chivas",
    "ajuste": 2,
    "cor1": "#e30613",
    "cor2": "#ffffff"
   },
   {
    "nome": "Tigres",
    "ajuste": 3,
    "cor1": "#ffd200",
    "cor2": "#003da5"
   },
   {
    "nome": "Monterrey",
    "ajuste": 3,
    "cor1": "#003da5",
    "cor2": "#ffffff"
   }
  ]
 },
 {
  "id": "USA",
  "nome": "Estados Unidos",
  "continente": "América do Norte",
  "forca": 71,
  "pool": "en",
  "clubes": [
   {
    "nome": "LA Galaxy",
    "ajuste": 3,
    "cor1": "#00245d",
    "cor2": "#ffd200"
   },
   {
    "nome": "Inter Miami",
    "ajuste": 4,
    "cor1": "#f5b6cd",
    "cor2": "#111111"
   },
   {
    "nome": "Seattle Sounders",
    "ajuste": 2,
    "cor1": "#5d9732",
    "cor2": "#003da5"
   },
   {
    "nome": "New York City",
    "ajuste": 2,
    "cor1": "#6cace4",
    "cor2": "#ffffff"
   }
  ]
 },
 {
  "id": "CAN",
  "nome": "Canadá",
  "continente": "América do Norte",
  "forca": 68,
  "pool": "en",
  "clubes": [
   {
    "nome": "Toronto FC",
    "ajuste": 2,
    "cor1": "#e30613",
    "cor2": "#111111"
   },
   {
    "nome": "Vancouver Whitecaps",
    "ajuste": 2,
    "cor1": "#ffffff",
    "cor2": "#003da5"
   }
  ]
 },
 {
  "id": "CRC",
  "nome": "Costa Rica",
  "continente": "América do Norte",
  "forca": 65,
  "pool": "es",
  "clubes": [
   {
    "nome": "Saprissa",
    "ajuste": 3,
    "cor1": "#5b2d8e",
    "cor2": "#ffffff"
   },
   {
    "nome": "Alajuelense",
    "ajuste": 2,
    "cor1": "#e30613",
    "cor2": "#111111"
   }
  ]
 },
 {
  "id": "ENG",
  "nome": "Inglaterra",
  "continente": "Europa",
  "forca": 84,
  "pool": "en",
  "clubes": [
   {
    "nome": "Manchester City",
    "ajuste": 6,
    "cor1": "#6cace4",
    "cor2": "#ffffff"
   },
   {
    "nome": "Arsenal",
    "ajuste": 5,
    "cor1": "#e30613",
    "cor2": "#ffffff"
   },
   {
    "nome": "Liverpool",
    "ajuste": 5,
    "cor1": "#c8102e",
    "cor2": "#ffffff"
   },
   {
    "nome": "Chelsea",
    "ajuste": 4,
    "cor1": "#034694",
    "cor2": "#ffffff"
   },
   {
    "nome": "Manchester United",
    "ajuste": 3,
    "cor1": "#da291c",
    "cor2": "#111111"
   },
   {
    "nome": "Tottenham",
    "ajuste": 3,
    "cor1": "#ffffff",
    "cor2": "#132257"
   }
  ]
 },
 {
  "id": "ESP",
  "nome": "Espanha",
  "continente": "Europa",
  "forca": 83,
  "pool": "es",
  "clubes": [
   {
    "nome": "Real Madrid",
    "ajuste": 7,
    "cor1": "#ffffff",
    "cor2": "#febe10"
   },
   {
    "nome": "Barcelona",
    "ajuste": 6,
    "cor1": "#a50044",
    "cor2": "#004d98"
   },
   {
    "nome": "Atlético de Madrid",
    "ajuste": 4,
    "cor1": "#cb3524",
    "cor2": "#ffffff"
   },
   {
    "nome": "Sevilla",
    "ajuste": 1,
    "cor1": "#ffffff",
    "cor2": "#e30613"
   },
   {
    "nome": "Real Sociedad",
    "ajuste": 1,
    "cor1": "#0067b1",
    "cor2": "#ffffff"
   }
  ]
 },
 {
  "id": "GER",
  "nome": "Alemanha",
  "continente": "Europa",
  "forca": 82,
  "pool": "de",
  "clubes": [
   {
    "nome": "Bayern de Munique",
    "ajuste": 6,
    "cor1": "#dc052d",
    "cor2": "#ffffff"
   },
   {
    "nome": "Borussia Dortmund",
    "ajuste": 4,
    "cor1": "#fde100",
    "cor2": "#111111"
   },
   {
    "nome": "RB Leipzig",
    "ajuste": 3,
    "cor1": "#ffffff",
    "cor2": "#dd001f"
   },
   {
    "nome": "Bayer Leverkusen",
    "ajuste": 4,
    "cor1": "#e32221",
    "cor2": "#111111"
   },
   {
    "nome": "Stuttgart",
    "ajuste": 1,
    "cor1": "#ffffff",
    "cor2": "#e30613"
   }
  ]
 },
 {
  "id": "ITA",
  "nome": "Itália",
  "continente": "Europa",
  "forca": 82,
  "pool": "it",
  "clubes": [
   {
    "nome": "Inter de Milão",
    "ajuste": 5,
    "cor1": "#0068a8",
    "cor2": "#111111"
   },
   {
    "nome": "Milan",
    "ajuste": 4,
    "cor1": "#fb090b",
    "cor2": "#111111"
   },
   {
    "nome": "Juventus",
    "ajuste": 4,
    "cor1": "#111111",
    "cor2": "#ffffff"
   },
   {
    "nome": "Napoli",
    "ajuste": 4,
    "cor1": "#12a0d7",
    "cor2": "#ffffff"
   },
   {
    "nome": "Roma",
    "ajuste": 2,
    "cor1": "#8e1f2f",
    "cor2": "#f0bc42"
   }
  ]
 },
 {
  "id": "FRA",
  "nome": "França",
  "continente": "Europa",
  "forca": 81,
  "pool": "fr",
  "clubes": [
   {
    "nome": "PSG",
    "ajuste": 7,
    "cor1": "#004170",
    "cor2": "#da291c"
   },
   {
    "nome": "Olympique de Marselha",
    "ajuste": 2,
    "cor1": "#ffffff",
    "cor2": "#2faee0"
   },
   {
    "nome": "Monaco",
    "ajuste": 2,
    "cor1": "#e63312",
    "cor2": "#ffffff"
   },
   {
    "nome": "Lille",
    "ajuste": 1,
    "cor1": "#e01e13",
    "cor2": "#111111"
   },
   {
    "nome": "Lyon",
    "ajuste": 1,
    "cor1": "#ffffff",
    "cor2": "#da0012"
   }
  ]
 },
 {
  "id": "POR",
  "nome": "Portugal",
  "continente": "Europa",
  "forca": 78,
  "pool": "pt",
  "clubes": [
   {
    "nome": "Benfica",
    "ajuste": 5,
    "cor1": "#e30613",
    "cor2": "#ffffff"
   },
   {
    "nome": "Porto",
    "ajuste": 5,
    "cor1": "#003da5",
    "cor2": "#ffffff"
   },
   {
    "nome": "Sporting",
    "ajuste": 5,
    "cor1": "#008057",
    "cor2": "#ffffff"
   },
   {
    "nome": "Braga",
    "ajuste": 2,
    "cor1": "#e30613",
    "cor2": "#ffffff"
   }
  ]
 },
 {
  "id": "NED",
  "nome": "Holanda",
  "continente": "Europa",
  "forca": 77,
  "pool": "nl",
  "clubes": [
   {
    "nome": "Ajax",
    "ajuste": 4,
    "cor1": "#d2122e",
    "cor2": "#ffffff"
   },
   {
    "nome": "PSV",
    "ajuste": 4,
    "cor1": "#ed1c24",
    "cor2": "#ffffff"
   },
   {
    "nome": "Feyenoord",
    "ajuste": 3,
    "cor1": "#e30613",
    "cor2": "#ffffff"
   },
   {
    "nome": "AZ Alkmaar",
    "ajuste": 1,
    "cor1": "#e30613",
    "cor2": "#ffffff"
   }
  ]
 },
 {
  "id": "BEL",
  "nome": "Bélgica",
  "continente": "Europa",
  "forca": 75,
  "pool": "nl",
  "clubes": [
   {
    "nome": "Club Brugge",
    "ajuste": 3,
    "cor1": "#003da5",
    "cor2": "#111111"
   },
   {
    "nome": "Anderlecht",
    "ajuste": 2,
    "cor1": "#5b2d8e",
    "cor2": "#ffffff"
   },
   {
    "nome": "Genk",
    "ajuste": 2,
    "cor1": "#003da5",
    "cor2": "#ffffff"
   }
  ]
 },
 {
  "id": "TUR",
  "nome": "Turquia",
  "continente": "Europa",
  "forca": 75,
  "pool": "tr",
  "clubes": [
   {
    "nome": "Galatasaray",
    "ajuste": 4,
    "cor1": "#e30613",
    "cor2": "#fdb912"
   },
   {
    "nome": "Fenerbahçe",
    "ajuste": 4,
    "cor1": "#ffed00",
    "cor2": "#003da5"
   },
   {
    "nome": "Beşiktaş",
    "ajuste": 2,
    "cor1": "#111111",
    "cor2": "#ffffff"
   }
  ]
 },
 {
  "id": "SCO",
  "nome": "Escócia",
  "continente": "Europa",
  "forca": 72,
  "pool": "en",
  "clubes": [
   {
    "nome": "Celtic",
    "ajuste": 4,
    "cor1": "#018749",
    "cor2": "#ffffff"
   },
   {
    "nome": "Rangers",
    "ajuste": 3,
    "cor1": "#003da5",
    "cor2": "#ffffff"
   }
  ]
 },
 {
  "id": "GRE",
  "nome": "Grécia",
  "continente": "Europa",
  "forca": 72,
  "pool": "gr",
  "clubes": [
   {
    "nome": "Olympiacos",
    "ajuste": 3,
    "cor1": "#e30613",
    "cor2": "#ffffff"
   },
   {
    "nome": "Panathinaikos",
    "ajuste": 2,
    "cor1": "#046a38",
    "cor2": "#ffffff"
   }
  ]
 },
 {
  "id": "AUT",
  "nome": "Áustria",
  "continente": "Europa",
  "forca": 73,
  "pool": "de",
  "clubes": [
   {
    "nome": "RB Salzburg",
    "ajuste": 4,
    "cor1": "#e30613",
    "cor2": "#ffffff"
   },
   {
    "nome": "Sturm Graz",
    "ajuste": 1,
    "cor1": "#111111",
    "cor2": "#ffffff"
   }
  ]
 },
 {
  "id": "SUI",
  "nome": "Suíça",
  "continente": "Europa",
  "forca": 73,
  "pool": "de",
  "clubes": [
   {
    "nome": "Young Boys",
    "ajuste": 3,
    "cor1": "#ffd200",
    "cor2": "#111111"
   },
   {
    "nome": "Basel",
    "ajuste": 2,
    "cor1": "#e30613",
    "cor2": "#003da5"
   }
  ]
 },
 {
  "id": "DEN",
  "nome": "Dinamarca",
  "continente": "Europa",
  "forca": 72,
  "pool": "nord",
  "clubes": [
   {
    "nome": "Copenhague",
    "ajuste": 3,
    "cor1": "#ffffff",
    "cor2": "#003da5"
   },
   {
    "nome": "Midtjylland",
    "ajuste": 2,
    "cor1": "#111111",
    "cor2": "#e30613"
   }
  ]
 },
 {
  "id": "NOR",
  "nome": "Noruega",
  "continente": "Europa",
  "forca": 71,
  "pool": "nord",
  "clubes": [
   {
    "nome": "Bodo/Glimt",
    "ajuste": 3,
    "cor1": "#ffd200",
    "cor2": "#111111"
   },
   {
    "nome": "Molde",
    "ajuste": 1,
    "cor1": "#003da5",
    "cor2": "#ffffff"
   }
  ]
 },
 {
  "id": "SWE",
  "nome": "Suécia",
  "continente": "Europa",
  "forca": 70,
  "pool": "nord",
  "clubes": [
   {
    "nome": "Malmö",
    "ajuste": 3,
    "cor1": "#6cace4",
    "cor2": "#ffffff"
   },
   {
    "nome": "AIK",
    "ajuste": 1,
    "cor1": "#111111",
    "cor2": "#ffd200"
   }
  ]
 },
 {
  "id": "POL",
  "nome": "Polônia",
  "continente": "Europa",
  "forca": 70,
  "pool": "slav",
  "clubes": [
   {
    "nome": "Legia Varsóvia",
    "ajuste": 2,
    "cor1": "#ffffff",
    "cor2": "#046a38"
   },
   {
    "nome": "Lech Poznan",
    "ajuste": 2,
    "cor1": "#003da5",
    "cor2": "#ffffff"
   }
  ]
 },
 {
  "id": "UKR",
  "nome": "Ucrânia",
  "continente": "Europa",
  "forca": 71,
  "pool": "slav",
  "clubes": [
   {
    "nome": "Shakhtar Donetsk",
    "ajuste": 4,
    "cor1": "#f26522",
    "cor2": "#111111"
   },
   {
    "nome": "Dínamo de Kiev",
    "ajuste": 3,
    "cor1": "#ffffff",
    "cor2": "#003da5"
   }
  ]
 },
 {
  "id": "CRO",
  "nome": "Croácia",
  "continente": "Europa",
  "forca": 71,
  "pool": "slav",
  "clubes": [
   {
    "nome": "Dínamo Zagreb",
    "ajuste": 3,
    "cor1": "#003da5",
    "cor2": "#ffffff"
   },
   {
    "nome": "Hajduk Split",
    "ajuste": 1,
    "cor1": "#ffffff",
    "cor2": "#003da5"
   }
  ]
 },
 {
  "id": "CZE",
  "nome": "República Tcheca",
  "continente": "Europa",
  "forca": 71,
  "pool": "slav",
  "clubes": [
   {
    "nome": "Sparta Praga",
    "ajuste": 3,
    "cor1": "#7a1f1f",
    "cor2": "#ffd200"
   },
   {
    "nome": "Slavia Praga",
    "ajuste": 3,
    "cor1": "#e30613",
    "cor2": "#ffffff"
   }
  ]
 },
 {
  "id": "EGY",
  "nome": "Egito",
  "continente": "África",
  "forca": 69,
  "pool": "arab",
  "clubes": [
   {
    "nome": "Al Ahly",
    "ajuste": 4,
    "cor1": "#e30613",
    "cor2": "#ffffff"
   },
   {
    "nome": "Zamalek",
    "ajuste": 2,
    "cor1": "#ffffff",
    "cor2": "#e30613"
   }
  ]
 },
 {
  "id": "MAR",
  "nome": "Marrocos",
  "continente": "África",
  "forca": 69,
  "pool": "arab",
  "clubes": [
   {
    "nome": "Wydad Casablanca",
    "ajuste": 3,
    "cor1": "#e30613",
    "cor2": "#ffffff"
   },
   {
    "nome": "Raja Casablanca",
    "ajuste": 2,
    "cor1": "#046a38",
    "cor2": "#ffffff"
   }
  ]
 },
 {
  "id": "NGA",
  "nome": "Nigéria",
  "continente": "África",
  "forca": 66,
  "pool": "afr",
  "clubes": [
   {
    "nome": "Enyimba",
    "ajuste": 2,
    "cor1": "#003da5",
    "cor2": "#ffffff"
   },
   {
    "nome": "Remo Stars",
    "ajuste": 1,
    "cor1": "#6cace4",
    "cor2": "#ffffff"
   }
  ]
 },
 {
  "id": "RSA",
  "nome": "África do Sul",
  "continente": "África",
  "forca": 68,
  "pool": "afr",
  "clubes": [
   {
    "nome": "Mamelodi Sundowns",
    "ajuste": 4,
    "cor1": "#ffd200",
    "cor2": "#046a38"
   },
   {
    "nome": "Orlando Pirates",
    "ajuste": 2,
    "cor1": "#111111",
    "cor2": "#ffffff"
   }
  ]
 },
 {
  "id": "ALG",
  "nome": "Argélia",
  "continente": "África",
  "forca": 67,
  "pool": "arab",
  "clubes": [
   {
    "nome": "CR Belouizdad",
    "ajuste": 2,
    "cor1": "#e30613",
    "cor2": "#ffffff"
   },
   {
    "nome": "MC Alger",
    "ajuste": 2,
    "cor1": "#046a38",
    "cor2": "#e30613"
   }
  ]
 },
 {
  "id": "TUN",
  "nome": "Tunísia",
  "continente": "África",
  "forca": 67,
  "pool": "arab",
  "clubes": [
   {
    "nome": "Espérance",
    "ajuste": 3,
    "cor1": "#e30613",
    "cor2": "#ffd200"
   },
   {
    "nome": "Étoile du Sahel",
    "ajuste": 1,
    "cor1": "#e30613",
    "cor2": "#ffffff"
   }
  ]
 },
 {
  "id": "GHA",
  "nome": "Gana",
  "continente": "África",
  "forca": 65,
  "pool": "afr",
  "clubes": [
   {
    "nome": "Asante Kotoko",
    "ajuste": 2,
    "cor1": "#e30613",
    "cor2": "#ffffff"
   },
   {
    "nome": "Hearts of Oak",
    "ajuste": 1,
    "cor1": "#e30613",
    "cor2": "#ffd200"
   }
  ]
 },
 {
  "id": "JPN",
  "nome": "Japão",
  "continente": "Ásia",
  "forca": 73,
  "pool": "jp",
  "clubes": [
   {
    "nome": "Kawasaki Frontale",
    "ajuste": 3,
    "cor1": "#6cace4",
    "cor2": "#111111"
   },
   {
    "nome": "Yokohama Marinos",
    "ajuste": 3,
    "cor1": "#003da5",
    "cor2": "#e30613"
   },
   {
    "nome": "Urawa Reds",
    "ajuste": 2,
    "cor1": "#e30613",
    "cor2": "#ffffff"
   }
  ]
 },
 {
  "id": "KOR",
  "nome": "Coreia do Sul",
  "continente": "Ásia",
  "forca": 72,
  "pool": "kr",
  "clubes": [
   {
    "nome": "Jeonbuk Hyundai",
    "ajuste": 3,
    "cor1": "#046a38",
    "cor2": "#ffffff"
   },
   {
    "nome": "Ulsan Hyundai",
    "ajuste": 3,
    "cor1": "#003da5",
    "cor2": "#ffd200"
   },
   {
    "nome": "FC Seoul",
    "ajuste": 1,
    "cor1": "#e30613",
    "cor2": "#111111"
   }
  ]
 },
 {
  "id": "SAU",
  "nome": "Arábia Saudita",
  "continente": "Ásia",
  "forca": 74,
  "pool": "arab",
  "clubes": [
   {
    "nome": "Al Hilal",
    "ajuste": 5,
    "cor1": "#003da5",
    "cor2": "#ffffff"
   },
   {
    "nome": "Al Nassr",
    "ajuste": 4,
    "cor1": "#ffd200",
    "cor2": "#003da5"
   },
   {
    "nome": "Al Ittihad",
    "ajuste": 3,
    "cor1": "#ffd200",
    "cor2": "#111111"
   }
  ]
 },
 {
  "id": "QAT",
  "nome": "Catar",
  "continente": "Ásia",
  "forca": 70,
  "pool": "arab",
  "clubes": [
   {
    "nome": "Al Sadd",
    "ajuste": 3,
    "cor1": "#ffffff",
    "cor2": "#111111"
   },
   {
    "nome": "Al Duhail",
    "ajuste": 2,
    "cor1": "#e30613",
    "cor2": "#ffffff"
   }
  ]
 },
 {
  "id": "CHN",
  "nome": "China",
  "continente": "Ásia",
  "forca": 69,
  "pool": "cn",
  "clubes": [
   {
    "nome": "Shanghai Port",
    "ajuste": 3,
    "cor1": "#e30613",
    "cor2": "#ffffff"
   },
   {
    "nome": "Shandong Taishan",
    "ajuste": 2,
    "cor1": "#f26522",
    "cor2": "#ffffff"
   }
  ]
 },
 {
  "id": "IRN",
  "nome": "Irã",
  "continente": "Ásia",
  "forca": 69,
  "pool": "arab",
  "clubes": [
   {
    "nome": "Persepolis",
    "ajuste": 3,
    "cor1": "#e30613",
    "cor2": "#ffffff"
   },
   {
    "nome": "Esteghlal",
    "ajuste": 2,
    "cor1": "#003da5",
    "cor2": "#ffffff"
   }
  ]
 },
 {
  "id": "IND",
  "nome": "Índia",
  "continente": "Ásia",
  "forca": 63,
  "pool": "in",
  "clubes": [
   {
    "nome": "Mumbai City",
    "ajuste": 2,
    "cor1": "#6cace4",
    "cor2": "#ffffff"
   },
   {
    "nome": "Mohun Bagan",
    "ajuste": 2,
    "cor1": "#046a38",
    "cor2": "#7a1f1f"
   }
  ]
 },
 {
  "id": "AUS",
  "nome": "Austrália",
  "continente": "Ásia",
  "forca": 68,
  "pool": "en",
  "clubes": [
   {
    "nome": "Sydney FC",
    "ajuste": 2,
    "cor1": "#6cace4",
    "cor2": "#111111"
   },
   {
    "nome": "Melbourne Victory",
    "ajuste": 2,
    "cor1": "#003da5",
    "cor2": "#ffffff"
   }
  ]
 },
 {
  "id": "NZL",
  "nome": "Nova Zelândia",
  "continente": "Oceania",
  "forca": 62,
  "pool": "en",
  "clubes": [
   {
    "nome": "Auckland City",
    "ajuste": 2,
    "cor1": "#003da5",
    "cor2": "#ffffff"
   },
   {
    "nome": "Wellington Phoenix",
    "ajuste": 2,
    "cor1": "#ffd200",
    "cor2": "#111111"
   }
  ]
 }
]

# Pools de nomes por região linguística: [prenomes, sobrenomes]
const NOMES: Dictionary = {
 "pt": [
  [
   "Gabriel",
   "Lucas",
   "Matheus",
   "Pedro",
   "Rafael",
   "Thiago",
   "Vinícius",
   "Bruno",
   "Felipe",
   "Rodrigo",
   "André",
   "Caio",
   "Daniel",
   "Eduardo",
   "Fernando",
   "Gustavo",
   "Henrique",
   "Igor",
   "João",
   "Kaique",
   "Leonardo",
   "Marcos",
   "Nathan",
   "Otávio",
   "Paulo",
   "Renan",
   "Samuel",
   "Victor",
   "Wesley",
   "Yuri",
   "Alan",
   "Breno",
   "Cícero",
   "Davi",
   "Enzo",
   "Fabrício",
   "Guilherme",
   "Hugo",
   "Ivan",
   "Jonas"
  ],
  [
   "Silva",
   "Santos",
   "Oliveira",
   "Souza",
   "Costa",
   "Pereira",
   "Almeida",
   "Ferreira",
   "Rodrigues",
   "Gomes",
   "Martins",
   "Araújo",
   "Ribeiro",
   "Carvalho",
   "Teixeira",
   "Moreira",
   "Cardoso",
   "Rocha",
   "Dias",
   "Nascimento",
   "Andrade",
   "Freitas",
   "Barbosa",
   "Pinto",
   "Cavalcanti",
   "Monteiro",
   "Fernandes",
   "Correia",
   "Melo",
   "Barros",
   "Freire",
   "Sales",
   "Vieira",
   "Campos",
   "Farias",
   "Macedo",
   "Peixoto",
   "Queiroz",
   "Ramos",
   "Tavares"
  ]
 ],
 "es": [
  [
   "Santiago",
   "Mateo",
   "Sebastián",
   "Alejandro",
   "Diego",
   "Javier",
   "Carlos",
   "Miguel",
   "Fernando",
   "Andrés",
   "Luis",
   "Jorge",
   "Pablo",
   "Ricardo",
   "Hugo",
   "Óscar",
   "Raúl",
   "Sergio",
   "Iván",
   "Álvaro",
   "Marcos",
   "Rubén",
   "Adrián",
   "Gonzalo",
   "Martín",
   "Nicolás",
   "Tomás",
   "Agustín",
   "Facundo",
   "Rodrigo",
   "Emiliano",
   "Joaquín",
   "Valentín",
   "Ignacio",
   "Bruno",
   "Kevin",
   "Bryan",
   "Cristian",
   "Damián",
   "Ezequiel"
  ],
  [
   "García",
   "Rodríguez",
   "González",
   "Fernández",
   "López",
   "Martínez",
   "Sánchez",
   "Pérez",
   "Gómez",
   "Díaz",
   "Torres",
   "Vázquez",
   "Romero",
   "Suárez",
   "Herrera",
   "Medina",
   "Castro",
   "Ortiz",
   "Núñez",
   "Méndez",
   "Chávez",
   "Guerrero",
   "Rojas",
   "Delgado",
   "Vega",
   "Cabrera",
   "Paredes",
   "Salazar",
   "Aguilar",
   "Fuentes",
   "Campos",
   "Carrillo",
   "Navarro",
   "Serrano",
   "Blanco",
   "Molina",
   "Morales",
   "Ortega",
   "Reyes",
   "Vargas"
  ]
 ],
 "en": [
  [
   "James",
   "Jack",
   "Harry",
   "Oliver",
   "George",
   "Charlie",
   "Thomas",
   "Jacob",
   "Alfie",
   "Freddie",
   "Oscar",
   "Arthur",
   "Leo",
   "Noah",
   "Archie",
   "Henry",
   "Joshua",
   "Alexander",
   "Daniel",
   "Samuel",
   "Joseph",
   "Luke",
   "Adam",
   "Ryan",
   "Nathan",
   "Ben",
   "Callum",
   "Liam",
   "Mason",
   "Ethan",
   "Logan",
   "Lucas",
   "Elijah",
   "Oliver",
   "Caleb",
   "Isaac",
   "Owen",
   "Dylan",
   "Aaron",
   "Connor"
  ],
  [
   "Smith",
   "Jones",
   "Taylor",
   "Brown",
   "Williams",
   "Wilson",
   "Johnson",
   "Davies",
   "Robinson",
   "Wright",
   "Thompson",
   "Evans",
   "Walker",
   "White",
   "Roberts",
   "Green",
   "Hall",
   "Wood",
   "Harris",
   "Martin",
   "Clarke",
   "Lewis",
   "Young",
   "King",
   "Baker",
   "Adams",
   "Nelson",
   "Hill",
   "Campbell",
   "Mitchell",
   "Carter",
   "Roberts",
   "Gomez",
   "Phillips",
   "Evans",
   "Turner",
   "Torres",
   "Parker",
   "Collins",
   "Edwards"
  ]
 ],
 "de": [
  [
   "Lukas",
   "Leon",
   "Finn",
   "Jonas",
   "Paul",
   "Elias",
   "Ben",
   "Noah",
   "Felix",
   "Maximilian",
   "Luca",
   "Henry",
   "Emil",
   "Anton",
   "Theo",
   "Moritz",
   "Julian",
   "Tim",
   "Jan",
   "Niklas",
   "Fabian",
   "Tobias",
   "Simon",
   "David",
   "Florian",
   "Sebastian",
   "Dominik",
   "Marcel",
   "Kevin",
   "Dennis",
   "Patrick",
   "Stefan",
   "Andreas",
   "Markus",
   "Christian",
   "Alexander",
   "Philipp",
   "Matthias",
   "Daniel",
   "Michael"
  ],
  [
   "Müller",
   "Schmidt",
   "Schneider",
   "Fischer",
   "Weber",
   "Meyer",
   "Wagner",
   "Becker",
   "Hoffmann",
   "Schulz",
   "Koch",
   "Bauer",
   "Richter",
   "Klein",
   "Wolf",
   "Neumann",
   "Schwarz",
   "Zimmermann",
   "Krüger",
   "Hoffmann",
   "Lang",
   "Vogel",
   "Frank",
   "Kaiser",
   "Fuchs",
   "Peters",
   "Lehmann",
   "Weiss",
   "Friedrich",
   "Lenz",
   "Keller",
   "Frey",
   "Wolff",
   "Pfeiffer",
   "Ludwig",
   "Simon",
   "Peters",
   "Götz",
   "Brandt",
   "Seidel"
  ]
 ],
 "fr": [
  [
   "Lucas",
   "Hugo",
   "Louis",
   "Gabriel",
   "Raphaël",
   "Arthur",
   "Jules",
   "Adam",
   "Maël",
   "Noah",
   "Ethan",
   "Paul",
   "Antoine",
   "Clément",
   "Maxime",
   "Thomas",
   "Alexandre",
   "Nicolas",
   "Julien",
   "Florian",
   "Kevin",
   "Baptiste",
   "Quentin",
   "Romain",
   "Adrien",
   "Victor",
   "Théo",
   "Mathis",
   "Nathan",
   "Enzo",
   "Kylian",
   "Ousmane",
   "Aurélien",
   "Dayot",
   "Ibrahima",
   "William",
   "Benjamin",
   "Olivier",
   "Antoine",
   "Marcus"
  ],
  [
   "Martin",
   "Bernard",
   "Dubois",
   "Thomas",
   "Robert",
   "Richard",
   "Petit",
   "Durand",
   "Leroy",
   "Moreau",
   "Simon",
   "Laurent",
   "Lefèvre",
   "Michel",
   "Garcia",
   "David",
   "Bertrand",
   "Roux",
   "Vincent",
   "Fournier",
   "Morel",
   "Girard",
   "André",
   "Lefebvre",
   "Mercier",
   "Dupont",
   "Lambert",
   "Bonnet",
   "François",
   "Martinez",
   "Legrand",
   "Garnier",
   "Faure",
   "Rousseau",
   "Blanc",
   "Guérin",
   "Muller",
   "Henry",
   "Roussel",
   "Nicolas"
  ]
 ],
 "it": [
  [
   "Francesco",
   "Alessandro",
   "Leonardo",
   "Lorenzo",
   "Mattia",
   "Andrea",
   "Gabriele",
   "Matteo",
   "Tommaso",
   "Riccardo",
   "Edoardo",
   "Federico",
   "Simone",
   "Davide",
   "Marco",
   "Luca",
   "Giovanni",
   "Stefano",
   "Fabio",
   "Alberto",
   "Nicola",
   "Paolo",
   "Roberto",
   "Massimo",
   "Claudio",
   "Daniele",
   "Salvatore",
   "Giuseppe",
   "Antonio",
   "Vincenzo",
   "Enrico",
   "Filippo",
   "Giacomo",
   "Pietro",
   "Samuele",
   "Emanuele",
   "Cristian",
   "Manuel",
   "Alessio",
   "Mirko"
  ],
  [
   "Rossi",
   "Russo",
   "Ferrari",
   "Greco",
   "Marino",
   "Moretti",
   "Conti",
   "Fitzgerald",
   "Bruno",
   "Rizzo",
   "Gallo",
   "Costa",
   "Fontana",
   "Santoro",
   "Mariani",
   "Rinaldi",
   "Caruso",
   "Ferrara",
   "Leone",
   "Longo",
   "Gentile",
   "Martinelli",
   "Vitale",
   "Lombardi",
   "Serra",
   "Coppola",
   "De Santis",
   "D Angelo",
   "Marchetti",
   "Parisi",
   "Villa",
   "Conte",
   "Ferraro",
   "Ferri",
   "Fabbri",
   "Bianco",
   "Marini",
   "Grasso",
   "Valentini",
   "Messina"
  ]
 ],
 "nl": [
  [
   "Daan",
   "Sem",
   "Lucas",
   "Finn",
   "Milan",
   "Levi",
   "Luuk",
   "Jesse",
   "Bram",
   "Thijs",
   "Stijn",
   "Tim",
   "Sven",
   "Lars",
   "Ruben",
   "Joris",
   "Bas",
   "Koen",
   "Wouter",
   "Sander",
   "Dennis",
   "Mark",
   "Rick",
   "Kevin",
   "Stefan",
   "Jeroen",
   "Maarten",
   "Bart",
   "Niels",
   "Tom",
   "Gijs",
   "Teun",
   "Floris",
   "Cas",
   "Pim",
   "Hidde",
   "Jelle",
   "Mees",
   "Tygo",
   "Rens"
  ],
  [
   "De Jong",
   "Jansen",
   "De Vries",
   "Van den Berg",
   "Van Dijk",
   "Bakker",
   "Janssen",
   "Visser",
   "Smit",
   "Meijer",
   "De Boer",
   "Mulder",
   "De Groot",
   "Bos",
   "Vos",
   "Peters",
   "Hendriks",
   "Van Leeuwen",
   "Dekker",
   "Brouwer",
   "De Wit",
   "Dijkstra",
   "Smits",
   "De Graaf",
   "Van der Meer",
   "Van der Linden",
   "Kok",
   "Jacobs",
   "De Haan",
   "Vermeer",
   "Van den Heuvel",
   "Van der Veen",
   "Van den Brink",
   "Scholten",
   "Van der Wal",
   "Postma",
   "Kuiper",
   "Veenstra",
   "Hoekstra",
   "Willems"
  ]
 ],
 "nord": [
  [
   "Liam",
   "Noah",
   "Oliver",
   "Elias",
   "Lucas",
   "William",
   "Aksel",
   "Emil",
   "Oskar",
   "Theodor",
   "Magnus",
   "Filip",
   "Henrik",
   "Anders",
   "Lars",
   "Erik",
   "Mikael",
   "Johan",
   "Andreas",
   "Thomas",
   "Christian",
   "Martin",
   "Daniel",
   "Jonas",
   "Emil",
   "Victor",
   "Hugo",
   "Adam",
   "Anton",
   "Albin",
   "Isak",
   "Elias",
   "Ludvig",
   "Melvin",
   "Nils",
   "Oscar",
   "Theo",
   "Viggo",
   "Wilmer",
   "Arvid"
  ],
  [
   "Andersen",
   "Johansen",
   "Olsen",
   "Larsen",
   "Hansen",
   "Pedersen",
   "Nilsen",
   "Kristiansen",
   "Jensen",
   "Karlsen",
   "Johnsen",
   "Pettersen",
   "Eriksen",
   "Berg",
   "Haugen",
   "Hagen",
   "Johannessen",
   "Andreassen",
   "Jacobsen",
   "Dahl",
   "Jørgensen",
   "Halvorsen",
   "Lund",
   "Sørensen",
   "Jakobsen",
   "Moen",
   "Gundersen",
   "Iversen",
   "Strand",
   "Solberg",
   "Martinsen",
   "Eide",
   "Knutsen",
   "Paulsen",
   "Bakken",
   "Kristoffersen",
   "Mathisen",
   "Lie",
   "Amundsen",
   "Nguyen"
  ]
 ],
 "slav": [
  [
   "Jan",
   "Jakub",
   "Mateusz",
   "Szymon",
   "Kacper",
   "Michał",
   "Filip",
   "Aleksander",
   "Franciszek",
   "Antoni",
   "Ivan",
   "Marko",
   "Luka",
   "Nikola",
   "Stefan",
   "Milan",
   "Dušan",
   "Nemanja",
   "Vladimir",
   "Dmitri",
   "Sergei",
   "Alexei",
   "Andrei",
   "Mikhail",
   "Pavel",
   "Tomas",
   "Martin",
   "Lukas",
   "David",
   "Adam",
   "Petr",
   "Ondrej",
   "Vaclav",
   "Jiri",
   "Karel",
   "Frantisek",
   "Josef",
   "Miroslav",
   "Zdenek",
   "Radek"
  ],
  [
   "Nowak",
   "Kowalski",
   "Wiśniewski",
   "Wójcik",
   "Kowalczyk",
   "Lewandowski",
   "Zielińska",
   "Szymański",
   "Woźniak",
   "Dąbrowski",
   "Kozłowski",
   "Jankowski",
   "Mazur",
   "Krawczyk",
   "Piotrowski",
   "Grabowski",
   "Nowakowski",
   "Pawłowski",
   "Michalak",
   "Nowicki",
   "Adamczyk",
   "Wieczorek",
   "Sikora",
   "Baran",
   "Rutkowski",
   "Michalski",
   "Szewczyk",
   "Ostrowski",
   "Tomaszewski",
   "Zalewski",
   "Wróbel",
   "Jasiński",
   "Marciniak",
   "Jaworski",
   "Malinowski",
   "Pawlak",
   "Witkowski",
   "Walczak",
   "Stępień",
   "Górski"
  ]
 ],
 "tr": [
  [
   "Mustafa",
   "Ahmet",
   "Mehmet",
   "Ali",
   "Hüseyin",
   "Hasan",
   "İbrahim",
   "İsmail",
   "Osman",
   "Yusuf",
   "Murat",
   "Ömer",
   "Ramazan",
   "Halil",
   "Süleyman",
   "Abdullah",
   "Mahmut",
   "Salih",
   "Recep",
   "Fatih",
   "Kadir",
   "Emre",
   "Burak",
   "Serkan",
   "Hakan",
   "Volkan",
   "Tolga",
   "Umut",
   "Can",
   "Deniz",
   "Eren",
   "Kerem",
   "Arda",
   "Baran",
   "Kaan",
   "Mert",
   "Onur",
   "Selim",
   "Tarik",
   "Yasin"
  ],
  [
   "Yılmaz",
   "Kaya",
   "Demir",
   "Şahin",
   "Çelik",
   "Yıldız",
   "Yıldırım",
   "Öztürk",
   "Aydın",
   "Özdemir",
   "Arslan",
   "Doğan",
   "Kılıç",
   "Aslan",
   "Çetin",
   "Kara",
   "Koç",
   "Kurt",
   "Özkan",
   "Şimşek",
   "Polat",
   "Korkmaz",
   "Çakır",
   "Erdoğan",
   "Yavuz",
   "Can",
   "Kaya",
   "Avcı",
   "Güneş",
   "Bulut",
   "Keskin",
   "Ünal",
   "Taş",
   "Köse",
   "Yalçın",
   "Tekin",
   "Güler",
   "Yıldırım",
   "Özer",
   "Şen"
  ]
 ],
 "gr": [
  [
   "Giorgos",
   "Dimitris",
   "Kostas",
   "Yannis",
   "Nikos",
   "Panagiotis",
   "Vasilis",
   "Christos",
   "Michalis",
   "Andreas",
   "Spyros",
   "Thanasis",
   "Alexandros",
   "Konstantinos",
   "Evangelos",
   "Stavros",
   "Antonis",
   "Grigoris",
   "Petros",
   "Stefanos",
   "Ilias",
   "Manolis",
   "Fotis",
   "Sotiris",
   "Aris",
   "Dionysis",
   "Lefteris",
   "Marios",
   "Tasos",
   "Vangelis",
   "Kiriakos",
   "Pavlos",
   "Sakis",
   "Stratos",
   "Theodoros",
   "Vassilis",
   "Yorgos",
   "Zisis",
   "Anastasios",
   "Charalambos"
  ],
  [
   "Papadopoulos",
   "Vlachos",
   "Angelopoulos",
   "Georgiou",
   "Papadakis",
   "Makris",
   "Katsaros",
   "Oikonomou",
   "Papageorgiou",
   "Kostopoulos",
   "Dimitriou",
   "Ioannou",
   "Panagiotopoulos",
   "Christodoulou",
   "Antoniou",
   "Vasileiou",
   "Nikolaou",
   "Petrou",
   "Alexiou",
   "Kiriakou",
   "Stavrou",
   "Mavros",
   "Kalogeropoulos",
   "Samaras",
   "Zervas",
   "Laskaris",
   "Raptis",
   "Sotiriou",
   "Marinos",
   "Kanelopoulos",
   "Triantafyllou",
   "Vlachopoulos",
   "Papazoglou",
   "Konstantinou",
   "Evangelou",
   "Michailidis",
   "Theodorou",
   "Grigoriou",
   "Andreou",
   "Spyrou"
  ]
 ],
 "arab": [
  [
   "Mohamed",
   "Ahmed",
   "Mahmoud",
   "Mostafa",
   "Karim",
   "Omar",
   "Youssef",
   "Ali",
   "Hassan",
   "Ibrahim",
   "Khaled",
   "Tarek",
   "Amr",
   "Sherif",
   "Hany",
   "Walid",
   "Samir",
   "Adel",
   "Nabil",
   "Rami",
   "Fadi",
   "Ziad",
   "Bilal",
   "Hussein",
   "Abbas",
   "Jamal",
   "Kamal",
   "Nasser",
   "Sami",
   "Tariq",
   "Yasser",
   "Zaid",
   "Faris",
   "Hamza",
   "Idris",
   "Jalal",
   "Kareem",
   "Malik",
   "Nadir",
   "Rashid"
  ],
  [
   "Haddad",
   "Khoury",
   "Aziz",
   "Mansour",
   "Saleh",
   "Nasser",
   "Habib",
   "Khalil",
   "Awad",
   "Barakat",
   "Sabbagh",
   "Hanna",
   "Khoury",
   "Azar",
   "Bitar",
   "Daher",
   "Farah",
   "Gerges",
   "Hakim",
   "Ibrahim",
   "Jabbour",
   "Karam",
   "Lahoud",
   "Matar",
   "Nader",
   "Obeid",
   "Qureshi",
   "Rahal",
   "Saab",
   "Tannous",
   "Younes",
   "Zein",
   "Aboud",
   "Boulos",
   "Chamoun",
   "Dagher",
   "Elia",
   "Fares",
   "Ghannam",
   "Hage"
  ]
 ],
 "afr": [
  [
   "Chinedu",
   "Emeka",
   "Ibrahim",
   "Musa",
   "Abdul",
   "Segun",
   "Tunde",
   "Femi",
   "Kola",
   "Dayo",
   "Kwame",
   "Kofi",
   "Yaw",
   "Kojo",
   "Kwabena",
   "Thabo",
   "Sipho",
   "Bongani",
   "Lunga",
   "Sibusiso",
   "Mandla",
   "Jabulani",
   "Themba",
   "Kagiso",
   "Tshepo",
   "Mpho",
   "Lerato",
   "Tebogo",
   "Kabelo",
   "Sifiso",
   "Ayanda",
   "Lindile",
   "Musa",
   "Blessing",
   "Chukwu",
   "Obinna",
   "Ifeanyi",
   "Uche",
   "Nnamdi",
   "Chidi"
  ],
  [
   "Okafor",
   "Adeyemi",
   "Ibrahim",
   "Bello",
   "Abubakar",
   "Okonkwo",
   "Eze",
   "Nwosu",
   "Adebayo",
   "Ogunleye",
   "Mensah",
   "Boateng",
   "Owusu",
   "Asante",
   "Appiah",
   "Ndlovu",
   "Maseko",
   "Khumalo",
   "Mokoena",
   "Dlamini",
   "Nkosi",
   "Mahlangu",
   "Pretorius",
   "Botha",
   "Van Wyk",
   "Du Plessis",
   "Molefe",
   "Baloyi",
   "Chauke",
   "Hadebe",
   "Zulu",
   "Mthembu",
   "Ngcobo",
   "Sithole",
   "Mabaso",
   "Cele",
   "Buthelezi",
   "Mnguni",
   "Shabalala",
   "Nxumalo"
  ]
 ],
 "jp": [
  [
   "Haruto",
   "Sota",
   "Yuto",
   "Hinata",
   "Riku",
   "Sora",
   "Yamato",
   "Kaito",
   "Ren",
   "Haruki",
   "Itsuki",
   "Yuki",
   "Takumi",
   "Sho",
   "Koki",
   "Daiki",
   "Ryota",
   "Shota",
   "Kazuki",
   "Yuya",
   "Naoki",
   "Tatsuya",
   "Hiroki",
   "Masaki",
   "Kenta",
   "Shinji",
   "Yosuke",
   "Takahiro",
   "Koji",
   "Satoshi",
   "Kenji",
   "Hiroshi",
   "Takeshi",
   "Akira",
   "Yuji",
   "Kazuya",
   "Shun",
   "Ryo",
   "Taichi",
   "Yuto"
  ],
  [
   "Sato",
   "Suzuki",
   "Takahashi",
   "Tanaka",
   "Watanabe",
   "Yamamoto",
   "Nakamura",
   "Kobayashi",
   "Ito",
   "Kato",
   "Yoshida",
   "Yamada",
   "Sasaki",
   "Yamaguchi",
   "Matsumoto",
   "Inoue",
   "Kimura",
   "Hayashi",
   "Shimizu",
   "Mori",
   "Yamazaki",
   "Ikeda",
   "Hashimoto",
   "Abe",
   "Ishikawa",
   "Yamashita",
   "Ogawa",
   "Nakajima",
   "Maeda",
   "Fujita",
   "Goto",
   "Okada",
   "Hasegawa",
   "Murakami",
   "Kondo",
   "Ishii",
   "Saito",
   "Sakamoto",
   "Endo",
   "Aoki"
  ]
 ],
 "kr": [
  [
   "Minjun",
   "Seojun",
   "Doyun",
   "Jiho",
   "Junseo",
   "Yejun",
   "Siwoo",
   "Jian",
   "Hyunwoo",
   "Jiwoo",
   "Seunghyun",
   "Donghyun",
   "Taehyun",
   "Sungmin",
   "Jaein",
   "Kyungmin",
   "Jongho",
   "Sangchul",
   "Youngho",
   "Jaeho",
   "Minho",
   "Jisung",
   "Heungmin",
   "Kangin",
   "Wooyoung",
   "Inbeom",
   "Jaesung",
   "Seungwoo",
   "Dongjun",
   "Hyunjun",
   "Minjae",
   "Seongjin",
   "Jaewoo",
   "Taemin",
   "Joonho",
   "Sangmin",
   "Kyuhyun",
   "Jongmin",
   "Hyunsoo",
   "Dongwoo"
  ],
  [
   "Kim",
   "Lee",
   "Park",
   "Choi",
   "Jung",
   "Kang",
   "Cho",
   "Yoon",
   "Jang",
   "Lim",
   "Han",
   "Oh",
   "Seo",
   "Kwon",
   "Hwang",
   "Ahn",
   "Yang",
   "Song",
   "Hong",
   "Jeon",
   "Bae",
   "Moon",
   "Baek",
   "Nam",
   "Sim",
   "Ha",
   "Kwak",
   "Sung",
   "Cha",
   "Joo",
   "Woo",
   "Koo",
   "Na",
   "Jeon",
   "Min",
   "Yoo",
   "Jin",
   "Ji",
   "Eom",
   "Chae"
  ]
 ],
 "cn": [
  [
   "Wei",
   "Jie",
   "Lei",
   "Tao",
   "Chao",
   "Qiang",
   "Peng",
   "Bin",
   "Jun",
   "Feng",
   "Gang",
   "Hui",
   "Kai",
   "Bo",
   "Yang",
   "Dong",
   "Xiang",
   "Ming",
   "Hao",
   "Cheng",
   "Long",
   "Fei",
   "Xin",
   "Yu",
   "Chen",
   "Lin",
   "Hao",
   "Zhi",
   "Rui",
   "Kun",
   "Fan",
   "Hang",
   "Jian",
   "Kang",
   "Liang",
   "Nan",
   "Ping",
   "Qing",
   "Ran",
   "Shan"
  ],
  [
   "Wang",
   "Li",
   "Zhang",
   "Liu",
   "Chen",
   "Yang",
   "Huang",
   "Zhou",
   "Wu",
   "Xu",
   "Sun",
   "Hu",
   "Zhu",
   "Gao",
   "Lin",
   "He",
   "Guo",
   "Ma",
   "Luo",
   "Liang",
   "Song",
   "Zheng",
   "Xie",
   "Han",
   "Tang",
   "Feng",
   "Yu",
   "Dong",
   "Xiao",
   "Cheng",
   "Cao",
   "Yuan",
   "Deng",
   "Xu",
   "Fu",
   "Shen",
   "Zeng",
   "Peng",
   "Lu",
   "Su"
  ]
 ],
 "in": [
  [
   "Aarav",
   "Vivaan",
   "Aditya",
   "Vihaan",
   "Arjun",
   "Sai",
   "Reyansh",
   "Krishna",
   "Ishaan",
   "Rohan",
   "Kabir",
   "Ananya",
   "Aadhya",
   "Myra",
   "Sara",
   "Ira",
   "Aarohi",
   "Navya",
   "Angel",
   "Pari",
   "Anika",
   "Rahul",
   "Rohit",
   "Suresh",
   "Rajesh",
   "Amit",
   "Sunil",
   "Anil",
   "Vijay",
   "Ajay",
   "Sanjay",
   "Deepak",
   "Manoj",
   "Ashok",
   "Ramesh",
   "Naresh",
   "Dinesh",
   "Mahesh",
   "Lokesh",
   "Yogesh"
  ],
  [
   "Sharma",
   "Verma",
   "Gupta",
   "Malhotra",
   "Bhatia",
   "Saxena",
   "Mehta",
   "Kapoor",
   "Khanna",
   "Arora",
   "Chopra",
   "Malik",
   "Ahluwalia",
   "Bedi",
   "Chawla",
   "Dhawan",
   "Grover",
   "Kohli",
   "Oberoi",
   "Sethi",
   "Tandon",
   "Wadhwa",
   "Anand",
   "Bajaj",
   "Chadha",
   "Duggal",
   "Gulati",
   "Kakkar",
   "Luthra",
   "Madan",
   "Nagpal",
   "Puri",
   "Rana",
   "Sahni",
   "Talwar",
   "Uppal",
   "Vohra",
   "Walia",
   "Yadav",
   "Zutshi"
  ]
 ]
}
