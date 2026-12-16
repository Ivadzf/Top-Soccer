package br.topsoccer.app.data

/*
 * Base inicial "mundo todo, enxuto" do Top Soccer (Lote 1).
 * Países e clubes reais (nomes são fatos); elencos são gerados por seed
 * em GeradorMundo — nenhum elenco real copiado de qualquer jogo.
 * Portado do protótipo web (top-soccer/js/data.js).
 */

data class ClubeDef(val nome: String, val ajusteForca: Int, val corPrincipal: String, val corSecundaria: String)

data class PaisDef(
    val id: String,
    val nome: String,
    val continente: String,
    val forcaLiga: Int,
    val poolNomes: String,
    val clubes: List<ClubeDef>
)

object BaseMundo {

    val PAISES: List<PaisDef> = listOf(
        PaisDef("BRA", "Brasil", "América do Sul", 76, "pt", listOf(
            ClubeDef("Flamengo", 5, "#c8102e", "#111111"),
            ClubeDef("Palmeiras", 5, "#046a38", "#ffffff"),
            ClubeDef("Corinthians", 3, "#111111", "#ffffff"),
            ClubeDef("São Paulo", 3, "#d71920", "#111111"),
            ClubeDef("Atlético Mineiro", 3, "#111111", "#ffffff"),
            ClubeDef("Grêmio", 2, "#0d80bf", "#111111"),
            ClubeDef("Internacional", 2, "#e30613", "#ffffff"),
            ClubeDef("Botafogo", 3, "#111111", "#ffffff")
        )),
        PaisDef("ARG", "Argentina", "América do Sul", 74, "es", listOf(
            ClubeDef("River Plate", 5, "#ffffff", "#e30613"),
            ClubeDef("Boca Juniors", 5, "#003da5", "#ffd200"),
            ClubeDef("Racing", 2, "#6cace4", "#ffffff"),
            ClubeDef("Independiente", 1, "#e30613", "#ffffff"),
            ClubeDef("San Lorenzo", 0, "#003da5", "#e30613")
        )),
        PaisDef("URU", "Uruguai", "América do Sul", 70, "es", listOf(
            ClubeDef("Peñarol", 4, "#ffd200", "#111111"),
            ClubeDef("Nacional", 4, "#ffffff", "#003da5"),
            ClubeDef("Defensor Sporting", 0, "#5b2d8e", "#ffffff")
        )),
        PaisDef("COL", "Colômbia", "América do Sul", 70, "es", listOf(
            ClubeDef("Atlético Nacional", 4, "#046a38", "#ffffff"),
            ClubeDef("Millonarios", 2, "#003da5", "#ffffff"),
            ClubeDef("América de Cali", 1, "#e30613", "#ffffff")
        )),
        PaisDef("CHI", "Chile", "América do Sul", 69, "es", listOf(
            ClubeDef("Colo-Colo", 4, "#ffffff", "#111111"),
            ClubeDef("Universidad de Chile", 3, "#003da5", "#e30613"),
            ClubeDef("Universidad Católica", 2, "#ffffff", "#6cace4")
        )),
        PaisDef("PER", "Peru", "América do Sul", 67, "es", listOf(
            ClubeDef("Alianza Lima", 3, "#003da5", "#ffffff"),
            ClubeDef("Universitario", 3, "#f5e6c8", "#7a1f1f")
        )),
        PaisDef("PAR", "Paraguai", "América do Sul", 68, "es", listOf(
            ClubeDef("Olimpia", 3, "#ffffff", "#111111"),
            ClubeDef("Cerro Porteño", 3, "#003da5", "#e30613")
        )),
        PaisDef("ECU", "Equador", "América do Sul", 69, "es", listOf(
            ClubeDef("LDU Quito", 3, "#ffffff", "#003da5"),
            ClubeDef("Barcelona de Guayaquil", 2, "#ffd200", "#111111")
        )),
        PaisDef("MEX", "México", "América do Norte", 72, "es", listOf(
            ClubeDef("América", 4, "#ffd200", "#003da5"),
            ClubeDef("Chivas", 2, "#e30613", "#ffffff"),
            ClubeDef("Tigres", 3, "#ffd200", "#003da5"),
            ClubeDef("Monterrey", 3, "#003da5", "#ffffff")
        )),
        PaisDef("USA", "Estados Unidos", "América do Norte", 71, "en", listOf(
            ClubeDef("LA Galaxy", 3, "#00245d", "#ffd200"),
            ClubeDef("Inter Miami", 4, "#f5b6cd", "#111111"),
            ClubeDef("Seattle Sounders", 2, "#5d9732", "#003da5"),
            ClubeDef("New York City", 2, "#6cace4", "#ffffff")
        )),
        PaisDef("CAN", "Canadá", "América do Norte", 68, "en", listOf(
            ClubeDef("Toronto FC", 2, "#e30613", "#111111"),
            ClubeDef("Vancouver Whitecaps", 2, "#ffffff", "#003da5")
        )),
        PaisDef("CRC", "Costa Rica", "América do Norte", 65, "es", listOf(
            ClubeDef("Saprissa", 3, "#5b2d8e", "#ffffff"),
            ClubeDef("Alajuelense", 2, "#e30613", "#111111")
        )),
        PaisDef("ENG", "Inglaterra", "Europa", 84, "en", listOf(
            ClubeDef("Manchester City", 6, "#6cace4", "#ffffff"),
            ClubeDef("Arsenal", 5, "#e30613", "#ffffff"),
            ClubeDef("Liverpool", 5, "#c8102e", "#ffffff"),
            ClubeDef("Chelsea", 4, "#034694", "#ffffff"),
            ClubeDef("Manchester United", 3, "#da291c", "#111111"),
            ClubeDef("Tottenham", 3, "#ffffff", "#132257")
        )),
        PaisDef("ESP", "Espanha", "Europa", 83, "es", listOf(
            ClubeDef("Real Madrid", 7, "#ffffff", "#febe10"),
            ClubeDef("Barcelona", 6, "#a50044", "#004d98"),
            ClubeDef("Atlético de Madrid", 4, "#cb3524", "#ffffff"),
            ClubeDef("Sevilla", 1, "#ffffff", "#e30613"),
            ClubeDef("Real Sociedad", 1, "#0067b1", "#ffffff")
        )),
        PaisDef("GER", "Alemanha", "Europa", 82, "de", listOf(
            ClubeDef("Bayern de Munique", 6, "#dc052d", "#ffffff"),
            ClubeDef("Borussia Dortmund", 4, "#fde100", "#111111"),
            ClubeDef("RB Leipzig", 3, "#ffffff", "#dd001f"),
            ClubeDef("Bayer Leverkusen", 4, "#e32221", "#111111"),
            ClubeDef("Stuttgart", 1, "#ffffff", "#e30613")
        )),
        PaisDef("ITA", "Itália", "Europa", 82, "it", listOf(
            ClubeDef("Inter de Milão", 5, "#0068a8", "#111111"),
            ClubeDef("Milan", 4, "#fb090b", "#111111"),
            ClubeDef("Juventus", 4, "#111111", "#ffffff"),
            ClubeDef("Napoli", 4, "#12a0d7", "#ffffff"),
            ClubeDef("Roma", 2, "#8e1f2f", "#f0bc42")
        )),
        PaisDef("FRA", "França", "Europa", 81, "fr", listOf(
            ClubeDef("PSG", 7, "#004170", "#da291c"),
            ClubeDef("Olympique de Marselha", 2, "#ffffff", "#2faee0"),
            ClubeDef("Monaco", 2, "#e63312", "#ffffff"),
            ClubeDef("Lille", 1, "#e01e13", "#111111"),
            ClubeDef("Lyon", 1, "#ffffff", "#da0012")
        )),
        PaisDef("POR", "Portugal", "Europa", 78, "pt", listOf(
            ClubeDef("Benfica", 5, "#e30613", "#ffffff"),
            ClubeDef("Porto", 5, "#003da5", "#ffffff"),
            ClubeDef("Sporting", 5, "#008057", "#ffffff"),
            ClubeDef("Braga", 2, "#e30613", "#ffffff")
        )),
        PaisDef("NED", "Holanda", "Europa", 77, "nl", listOf(
            ClubeDef("Ajax", 4, "#d2122e", "#ffffff"),
            ClubeDef("PSV", 4, "#ed1c24", "#ffffff"),
            ClubeDef("Feyenoord", 3, "#e30613", "#ffffff"),
            ClubeDef("AZ Alkmaar", 1, "#e30613", "#ffffff")
        )),
        PaisDef("BEL", "Bélgica", "Europa", 75, "nl", listOf(
            ClubeDef("Club Brugge", 3, "#003da5", "#111111"),
            ClubeDef("Anderlecht", 2, "#5b2d8e", "#ffffff"),
            ClubeDef("Genk", 2, "#003da5", "#ffffff")
        )),
        PaisDef("TUR", "Turquia", "Europa", 75, "tr", listOf(
            ClubeDef("Galatasaray", 4, "#e30613", "#fdb912"),
            ClubeDef("Fenerbahçe", 4, "#ffed00", "#003da5"),
            ClubeDef("Beşiktaş", 2, "#111111", "#ffffff")
        )),
        PaisDef("SCO", "Escócia", "Europa", 72, "en", listOf(
            ClubeDef("Celtic", 4, "#018749", "#ffffff"),
            ClubeDef("Rangers", 3, "#003da5", "#ffffff")
        )),
        PaisDef("GRE", "Grécia", "Europa", 72, "gr", listOf(
            ClubeDef("Olympiacos", 3, "#e30613", "#ffffff"),
            ClubeDef("Panathinaikos", 2, "#046a38", "#ffffff")
        )),
        PaisDef("AUT", "Áustria", "Europa", 73, "de", listOf(
            ClubeDef("RB Salzburg", 4, "#e30613", "#ffffff"),
            ClubeDef("Sturm Graz", 1, "#111111", "#ffffff")
        )),
        PaisDef("SUI", "Suíça", "Europa", 73, "de", listOf(
            ClubeDef("Young Boys", 3, "#ffd200", "#111111"),
            ClubeDef("Basel", 2, "#e30613", "#003da5")
        )),
        PaisDef("DEN", "Dinamarca", "Europa", 72, "nord", listOf(
            ClubeDef("Copenhague", 3, "#ffffff", "#003da5"),
            ClubeDef("Midtjylland", 2, "#111111", "#e30613")
        )),
        PaisDef("NOR", "Noruega", "Europa", 71, "nord", listOf(
            ClubeDef("Bodo/Glimt", 3, "#ffd200", "#111111"),
            ClubeDef("Molde", 1, "#003da5", "#ffffff")
        )),
        PaisDef("SWE", "Suécia", "Europa", 70, "nord", listOf(
            ClubeDef("Malmö", 3, "#6cace4", "#ffffff"),
            ClubeDef("AIK", 1, "#111111", "#ffd200")
        )),
        PaisDef("POL", "Polônia", "Europa", 70, "slav", listOf(
            ClubeDef("Legia Varsóvia", 2, "#ffffff", "#046a38"),
            ClubeDef("Lech Poznan", 2, "#003da5", "#ffffff")
        )),
        PaisDef("UKR", "Ucrânia", "Europa", 71, "slav", listOf(
            ClubeDef("Shakhtar Donetsk", 4, "#f26522", "#111111"),
            ClubeDef("Dínamo de Kiev", 3, "#ffffff", "#003da5")
        )),
        PaisDef("CRO", "Croácia", "Europa", 71, "slav", listOf(
            ClubeDef("Dínamo Zagreb", 3, "#003da5", "#ffffff"),
            ClubeDef("Hajduk Split", 1, "#ffffff", "#003da5")
        )),
        PaisDef("CZE", "República Tcheca", "Europa", 71, "slav", listOf(
            ClubeDef("Sparta Praga", 3, "#7a1f1f", "#ffd200"),
            ClubeDef("Slavia Praga", 3, "#e30613", "#ffffff")
        )),
        PaisDef("EGY", "Egito", "África", 69, "arab", listOf(
            ClubeDef("Al Ahly", 4, "#e30613", "#ffffff"),
            ClubeDef("Zamalek", 2, "#ffffff", "#e30613")
        )),
        PaisDef("MAR", "Marrocos", "África", 69, "arab", listOf(
            ClubeDef("Wydad Casablanca", 3, "#e30613", "#ffffff"),
            ClubeDef("Raja Casablanca", 2, "#046a38", "#ffffff")
        )),
        PaisDef("NGA", "Nigéria", "África", 66, "afr", listOf(
            ClubeDef("Enyimba", 2, "#003da5", "#ffffff"),
            ClubeDef("Remo Stars", 1, "#6cace4", "#ffffff")
        )),
        PaisDef("RSA", "África do Sul", "África", 68, "afr", listOf(
            ClubeDef("Mamelodi Sundowns", 4, "#ffd200", "#046a38"),
            ClubeDef("Orlando Pirates", 2, "#111111", "#ffffff")
        )),
        PaisDef("ALG", "Argélia", "África", 67, "arab", listOf(
            ClubeDef("CR Belouizdad", 2, "#e30613", "#ffffff"),
            ClubeDef("MC Alger", 2, "#046a38", "#e30613")
        )),
        PaisDef("TUN", "Tunísia", "África", 67, "arab", listOf(
            ClubeDef("Espérance", 3, "#e30613", "#ffd200"),
            ClubeDef("Étoile du Sahel", 1, "#e30613", "#ffffff")
        )),
        PaisDef("GHA", "Gana", "África", 65, "afr", listOf(
            ClubeDef("Asante Kotoko", 2, "#e30613", "#ffffff"),
            ClubeDef("Hearts of Oak", 1, "#e30613", "#ffd200")
        )),
        PaisDef("JPN", "Japão", "Ásia", 73, "jp", listOf(
            ClubeDef("Kawasaki Frontale", 3, "#6cace4", "#111111"),
            ClubeDef("Yokohama Marinos", 3, "#003da5", "#e30613"),
            ClubeDef("Urawa Reds", 2, "#e30613", "#ffffff")
        )),
        PaisDef("KOR", "Coreia do Sul", "Ásia", 72, "kr", listOf(
            ClubeDef("Jeonbuk Hyundai", 3, "#046a38", "#ffffff"),
            ClubeDef("Ulsan Hyundai", 3, "#003da5", "#ffd200"),
            ClubeDef("FC Seoul", 1, "#e30613", "#111111")
        )),
        PaisDef("SAU", "Arábia Saudita", "Ásia", 74, "arab", listOf(
            ClubeDef("Al Hilal", 5, "#003da5", "#ffffff"),
            ClubeDef("Al Nassr", 4, "#ffd200", "#003da5"),
            ClubeDef("Al Ittihad", 3, "#ffd200", "#111111")
        )),
        PaisDef("QAT", "Catar", "Ásia", 70, "arab", listOf(
            ClubeDef("Al Sadd", 3, "#ffffff", "#111111"),
            ClubeDef("Al Duhail", 2, "#e30613", "#ffffff")
        )),
        PaisDef("CHN", "China", "Ásia", 69, "cn", listOf(
            ClubeDef("Shanghai Port", 3, "#e30613", "#ffffff"),
            ClubeDef("Shandong Taishan", 2, "#f26522", "#ffffff")
        )),
        PaisDef("IRN", "Irã", "Ásia", 69, "arab", listOf(
            ClubeDef("Persepolis", 3, "#e30613", "#ffffff"),
            ClubeDef("Esteghlal", 2, "#003da5", "#ffffff")
        )),
        PaisDef("IND", "Índia", "Ásia", 63, "in", listOf(
            ClubeDef("Mumbai City", 2, "#6cace4", "#ffffff"),
            ClubeDef("Mohun Bagan", 2, "#046a38", "#7a1f1f")
        )),
        PaisDef("AUS", "Austrália", "Ásia", 68, "en", listOf(
            ClubeDef("Sydney FC", 2, "#6cace4", "#111111"),
            ClubeDef("Melbourne Victory", 2, "#003da5", "#ffffff")
        )),
        PaisDef("NZL", "Nova Zelândia", "Oceania", 62, "en", listOf(
            ClubeDef("Auckland City", 2, "#003da5", "#ffffff"),
            ClubeDef("Wellington Phoenix", 2, "#ffd200", "#111111")
        ))
    )

    /** Pools de nomes gerados por região linguística: (prenomes, sobrenomes). */
    val NOMES: Map<String, Pair<List<String>, List<String>>> = mapOf(
        "pt" to (listOf("Gabriel", "Lucas", "Matheus", "Pedro", "Rafael", "Thiago", "Vinícius", "Bruno", "Felipe", "Rodrigo", "André", "Caio", "Daniel", "Eduardo", "Fernando", "Gustavo", "Henrique", "Igor", "João", "Kaique", "Leonardo", "Marcos", "Nathan", "Otávio", "Paulo", "Renan", "Samuel", "Victor", "Wesley", "Yuri", "Alan", "Breno", "Cícero", "Davi", "Enzo", "Fabrício", "Guilherme", "Hugo", "Ivan", "Jonas") to listOf("Silva", "Santos", "Oliveira", "Souza", "Costa", "Pereira", "Almeida", "Ferreira", "Rodrigues", "Gomes", "Martins", "Araújo", "Ribeiro", "Carvalho", "Teixeira", "Moreira", "Cardoso", "Rocha", "Dias", "Nascimento", "Andrade", "Freitas", "Barbosa", "Pinto", "Cavalcanti", "Monteiro", "Fernandes", "Correia", "Melo", "Barros", "Freire", "Sales", "Vieira", "Campos", "Farias", "Macedo", "Peixoto", "Queiroz", "Ramos", "Tavares")),
        "es" to (listOf("Santiago", "Mateo", "Sebastián", "Alejandro", "Diego", "Javier", "Carlos", "Miguel", "Fernando", "Andrés", "Luis", "Jorge", "Pablo", "Ricardo", "Hugo", "Óscar", "Raúl", "Sergio", "Iván", "Álvaro", "Marcos", "Rubén", "Adrián", "Gonzalo", "Martín", "Nicolás", "Tomás", "Agustín", "Facundo", "Rodrigo", "Emiliano", "Joaquín", "Valentín", "Ignacio", "Bruno", "Kevin", "Bryan", "Cristian", "Damián", "Ezequiel") to listOf("García", "Rodríguez", "González", "Fernández", "López", "Martínez", "Sánchez", "Pérez", "Gómez", "Díaz", "Torres", "Vázquez", "Romero", "Suárez", "Herrera", "Medina", "Castro", "Ortiz", "Núñez", "Méndez", "Chávez", "Guerrero", "Rojas", "Delgado", "Vega", "Cabrera", "Paredes", "Salazar", "Aguilar", "Fuentes", "Campos", "Carrillo", "Navarro", "Serrano", "Blanco", "Molina", "Morales", "Ortega", "Reyes", "Vargas")),
        "en" to (listOf("James", "Jack", "Harry", "Oliver", "George", "Charlie", "Thomas", "Jacob", "Alfie", "Freddie", "Oscar", "Arthur", "Leo", "Noah", "Archie", "Henry", "Joshua", "Alexander", "Daniel", "Samuel", "Joseph", "Luke", "Adam", "Ryan", "Nathan", "Ben", "Callum", "Liam", "Mason", "Ethan", "Logan", "Lucas", "Elijah", "Oliver", "Caleb", "Isaac", "Owen", "Dylan", "Aaron", "Connor") to listOf("Smith", "Jones", "Taylor", "Brown", "Williams", "Wilson", "Johnson", "Davies", "Robinson", "Wright", "Thompson", "Evans", "Walker", "White", "Roberts", "Green", "Hall", "Wood", "Harris", "Martin", "Clarke", "Lewis", "Young", "King", "Baker", "Adams", "Nelson", "Hill", "Campbell", "Mitchell", "Carter", "Roberts", "Gomez", "Phillips", "Evans", "Turner", "Torres", "Parker", "Collins", "Edwards")),
        "de" to (listOf("Lukas", "Leon", "Finn", "Jonas", "Paul", "Elias", "Ben", "Noah", "Felix", "Maximilian", "Luca", "Henry", "Emil", "Anton", "Theo", "Moritz", "Julian", "Tim", "Jan", "Niklas", "Fabian", "Tobias", "Simon", "David", "Florian", "Sebastian", "Dominik", "Marcel", "Kevin", "Dennis", "Patrick", "Stefan", "Andreas", "Markus", "Christian", "Alexander", "Philipp", "Matthias", "Daniel", "Michael") to listOf("Müller", "Schmidt", "Schneider", "Fischer", "Weber", "Meyer", "Wagner", "Becker", "Hoffmann", "Schulz", "Koch", "Bauer", "Richter", "Klein", "Wolf", "Neumann", "Schwarz", "Zimmermann", "Krüger", "Hoffmann", "Lang", "Vogel", "Frank", "Kaiser", "Fuchs", "Peters", "Lehmann", "Weiss", "Friedrich", "Lenz", "Keller", "Frey", "Wolff", "Pfeiffer", "Ludwig", "Simon", "Peters", "Götz", "Brandt", "Seidel")),
        "fr" to (listOf("Lucas", "Hugo", "Louis", "Gabriel", "Raphaël", "Arthur", "Jules", "Adam", "Maël", "Noah", "Ethan", "Paul", "Antoine", "Clément", "Maxime", "Thomas", "Alexandre", "Nicolas", "Julien", "Florian", "Kevin", "Baptiste", "Quentin", "Romain", "Adrien", "Victor", "Théo", "Mathis", "Nathan", "Enzo", "Kylian", "Ousmane", "Aurélien", "Dayot", "Ibrahima", "William", "Benjamin", "Olivier", "Antoine", "Marcus") to listOf("Martin", "Bernard", "Dubois", "Thomas", "Robert", "Richard", "Petit", "Durand", "Leroy", "Moreau", "Simon", "Laurent", "Lefèvre", "Michel", "Garcia", "David", "Bertrand", "Roux", "Vincent", "Fournier", "Morel", "Girard", "André", "Lefebvre", "Mercier", "Dupont", "Lambert", "Bonnet", "François", "Martinez", "Legrand", "Garnier", "Faure", "Rousseau", "Blanc", "Guérin", "Muller", "Henry", "Roussel", "Nicolas")),
        "it" to (listOf("Francesco", "Alessandro", "Leonardo", "Lorenzo", "Mattia", "Andrea", "Gabriele", "Matteo", "Tommaso", "Riccardo", "Edoardo", "Federico", "Simone", "Davide", "Marco", "Luca", "Giovanni", "Stefano", "Fabio", "Alberto", "Nicola", "Paolo", "Roberto", "Massimo", "Claudio", "Daniele", "Salvatore", "Giuseppe", "Antonio", "Vincenzo", "Enrico", "Filippo", "Giacomo", "Pietro", "Samuele", "Emanuele", "Cristian", "Manuel", "Alessio", "Mirko") to listOf("Rossi", "Russo", "Ferrari", "Greco", "Marino", "Moretti", "Conti", "Fitzgerald", "Bruno", "Rizzo", "Gallo", "Costa", "Fontana", "Santoro", "Mariani", "Rinaldi", "Caruso", "Ferrara", "Leone", "Longo", "Gentile", "Martinelli", "Vitale", "Lombardi", "Serra", "Coppola", "De Santis", "D Angelo", "Marchetti", "Parisi", "Villa", "Conte", "Ferraro", "Ferri", "Fabbri", "Bianco", "Marini", "Grasso", "Valentini", "Messina")),
        "nl" to (listOf("Daan", "Sem", "Lucas", "Finn", "Milan", "Levi", "Luuk", "Jesse", "Bram", "Thijs", "Stijn", "Tim", "Sven", "Lars", "Ruben", "Joris", "Bas", "Koen", "Wouter", "Sander", "Dennis", "Mark", "Rick", "Kevin", "Stefan", "Jeroen", "Maarten", "Bart", "Niels", "Tom", "Gijs", "Teun", "Floris", "Cas", "Pim", "Hidde", "Jelle", "Mees", "Tygo", "Rens") to listOf("De Jong", "Jansen", "De Vries", "Van den Berg", "Van Dijk", "Bakker", "Janssen", "Visser", "Smit", "Meijer", "De Boer", "Mulder", "De Groot", "Bos", "Vos", "Peters", "Hendriks", "Van Leeuwen", "Dekker", "Brouwer", "De Wit", "Dijkstra", "Smits", "De Graaf", "Van der Meer", "Van der Linden", "Kok", "Jacobs", "De Haan", "Vermeer", "Van den Heuvel", "Van der Veen", "Van den Brink", "Scholten", "Van der Wal", "Postma", "Kuiper", "Veenstra", "Hoekstra", "Willems")),
        "nord" to (listOf("Liam", "Noah", "Oliver", "Elias", "Lucas", "William", "Aksel", "Emil", "Oskar", "Theodor", "Magnus", "Filip", "Henrik", "Anders", "Lars", "Erik", "Mikael", "Johan", "Andreas", "Thomas", "Christian", "Martin", "Daniel", "Jonas", "Emil", "Victor", "Hugo", "Adam", "Anton", "Albin", "Isak", "Elias", "Ludvig", "Melvin", "Nils", "Oscar", "Theo", "Viggo", "Wilmer", "Arvid") to listOf("Andersen", "Johansen", "Olsen", "Larsen", "Hansen", "Pedersen", "Nilsen", "Kristiansen", "Jensen", "Karlsen", "Johnsen", "Pettersen", "Eriksen", "Berg", "Haugen", "Hagen", "Johannessen", "Andreassen", "Jacobsen", "Dahl", "Jørgensen", "Halvorsen", "Lund", "Sørensen", "Jakobsen", "Moen", "Gundersen", "Iversen", "Strand", "Solberg", "Martinsen", "Eide", "Knutsen", "Paulsen", "Bakken", "Kristoffersen", "Mathisen", "Lie", "Amundsen", "Nguyen")),
        "slav" to (listOf("Jan", "Jakub", "Mateusz", "Szymon", "Kacper", "Michał", "Filip", "Aleksander", "Franciszek", "Antoni", "Ivan", "Marko", "Luka", "Nikola", "Stefan", "Milan", "Dušan", "Nemanja", "Vladimir", "Dmitri", "Sergei", "Alexei", "Andrei", "Mikhail", "Pavel", "Tomas", "Martin", "Lukas", "David", "Adam", "Petr", "Ondrej", "Vaclav", "Jiri", "Karel", "Frantisek", "Josef", "Miroslav", "Zdenek", "Radek") to listOf("Nowak", "Kowalski", "Wiśniewski", "Wójcik", "Kowalczyk", "Lewandowski", "Zielińska", "Szymański", "Woźniak", "Dąbrowski", "Kozłowski", "Jankowski", "Mazur", "Krawczyk", "Piotrowski", "Grabowski", "Nowakowski", "Pawłowski", "Michalak", "Nowicki", "Adamczyk", "Wieczorek", "Sikora", "Baran", "Rutkowski", "Michalski", "Szewczyk", "Ostrowski", "Tomaszewski", "Zalewski", "Wróbel", "Jasiński", "Marciniak", "Jaworski", "Malinowski", "Pawlak", "Witkowski", "Walczak", "Stępień", "Górski")),
        "tr" to (listOf("Mustafa", "Ahmet", "Mehmet", "Ali", "Hüseyin", "Hasan", "İbrahim", "İsmail", "Osman", "Yusuf", "Murat", "Ömer", "Ramazan", "Halil", "Süleyman", "Abdullah", "Mahmut", "Salih", "Recep", "Fatih", "Kadir", "Emre", "Burak", "Serkan", "Hakan", "Volkan", "Tolga", "Umut", "Can", "Deniz", "Eren", "Kerem", "Arda", "Baran", "Kaan", "Mert", "Onur", "Selim", "Tarik", "Yasin") to listOf("Yılmaz", "Kaya", "Demir", "Şahin", "Çelik", "Yıldız", "Yıldırım", "Öztürk", "Aydın", "Özdemir", "Arslan", "Doğan", "Kılıç", "Aslan", "Çetin", "Kara", "Koç", "Kurt", "Özkan", "Şimşek", "Polat", "Korkmaz", "Çakır", "Erdoğan", "Yavuz", "Can", "Kaya", "Avcı", "Güneş", "Bulut", "Keskin", "Ünal", "Taş", "Köse", "Yalçın", "Tekin", "Güler", "Yıldırım", "Özer", "Şen")),
        "gr" to (listOf("Giorgos", "Dimitris", "Kostas", "Yannis", "Nikos", "Panagiotis", "Vasilis", "Christos", "Michalis", "Andreas", "Spyros", "Thanasis", "Alexandros", "Konstantinos", "Evangelos", "Stavros", "Antonis", "Grigoris", "Petros", "Stefanos", "Ilias", "Manolis", "Fotis", "Sotiris", "Aris", "Dionysis", "Lefteris", "Marios", "Tasos", "Vangelis", "Kiriakos", "Pavlos", "Sakis", "Stratos", "Theodoros", "Vassilis", "Yorgos", "Zisis", "Anastasios", "Charalambos") to listOf("Papadopoulos", "Vlachos", "Angelopoulos", "Georgiou", "Papadakis", "Makris", "Katsaros", "Oikonomou", "Papageorgiou", "Kostopoulos", "Dimitriou", "Ioannou", "Panagiotopoulos", "Christodoulou", "Antoniou", "Vasileiou", "Nikolaou", "Petrou", "Alexiou", "Kiriakou", "Stavrou", "Mavros", "Kalogeropoulos", "Samaras", "Zervas", "Laskaris", "Raptis", "Sotiriou", "Marinos", "Kanelopoulos", "Triantafyllou", "Vlachopoulos", "Papazoglou", "Konstantinou", "Evangelou", "Michailidis", "Theodorou", "Grigoriou", "Andreou", "Spyrou")),
        "arab" to (listOf("Mohamed", "Ahmed", "Mahmoud", "Mostafa", "Karim", "Omar", "Youssef", "Ali", "Hassan", "Ibrahim", "Khaled", "Tarek", "Amr", "Sherif", "Hany", "Walid", "Samir", "Adel", "Nabil", "Rami", "Fadi", "Ziad", "Bilal", "Hussein", "Abbas", "Jamal", "Kamal", "Nasser", "Sami", "Tariq", "Yasser", "Zaid", "Faris", "Hamza", "Idris", "Jalal", "Kareem", "Malik", "Nadir", "Rashid") to listOf("Haddad", "Khoury", "Aziz", "Mansour", "Saleh", "Nasser", "Habib", "Khalil", "Awad", "Barakat", "Sabbagh", "Hanna", "Khoury", "Azar", "Bitar", "Daher", "Farah", "Gerges", "Hakim", "Ibrahim", "Jabbour", "Karam", "Lahoud", "Matar", "Nader", "Obeid", "Qureshi", "Rahal", "Saab", "Tannous", "Younes", "Zein", "Aboud", "Boulos", "Chamoun", "Dagher", "Elia", "Fares", "Ghannam", "Hage")),
        "afr" to (listOf("Chinedu", "Emeka", "Ibrahim", "Musa", "Abdul", "Segun", "Tunde", "Femi", "Kola", "Dayo", "Kwame", "Kofi", "Yaw", "Kojo", "Kwabena", "Thabo", "Sipho", "Bongani", "Lunga", "Sibusiso", "Mandla", "Jabulani", "Themba", "Kagiso", "Tshepo", "Mpho", "Lerato", "Tebogo", "Kabelo", "Sifiso", "Ayanda", "Lindile", "Musa", "Blessing", "Chukwu", "Obinna", "Ifeanyi", "Uche", "Nnamdi", "Chidi") to listOf("Okafor", "Adeyemi", "Ibrahim", "Bello", "Abubakar", "Okonkwo", "Eze", "Nwosu", "Adebayo", "Ogunleye", "Mensah", "Boateng", "Owusu", "Asante", "Appiah", "Ndlovu", "Maseko", "Khumalo", "Mokoena", "Dlamini", "Nkosi", "Mahlangu", "Pretorius", "Botha", "Van Wyk", "Du Plessis", "Molefe", "Baloyi", "Chauke", "Hadebe", "Zulu", "Mthembu", "Ngcobo", "Sithole", "Mabaso", "Cele", "Buthelezi", "Mnguni", "Shabalala", "Nxumalo")),
        "jp" to (listOf("Haruto", "Sota", "Yuto", "Hinata", "Riku", "Sora", "Yamato", "Kaito", "Ren", "Haruki", "Itsuki", "Yuki", "Takumi", "Sho", "Koki", "Daiki", "Ryota", "Shota", "Kazuki", "Yuya", "Naoki", "Tatsuya", "Hiroki", "Masaki", "Kenta", "Shinji", "Yosuke", "Takahiro", "Koji", "Satoshi", "Kenji", "Hiroshi", "Takeshi", "Akira", "Yuji", "Kazuya", "Shun", "Ryo", "Taichi", "Yuto") to listOf("Sato", "Suzuki", "Takahashi", "Tanaka", "Watanabe", "Yamamoto", "Nakamura", "Kobayashi", "Ito", "Kato", "Yoshida", "Yamada", "Sasaki", "Yamaguchi", "Matsumoto", "Inoue", "Kimura", "Hayashi", "Shimizu", "Mori", "Yamazaki", "Ikeda", "Hashimoto", "Abe", "Ishikawa", "Yamashita", "Ogawa", "Nakajima", "Maeda", "Fujita", "Goto", "Okada", "Hasegawa", "Murakami", "Kondo", "Ishii", "Saito", "Sakamoto", "Endo", "Aoki")),
        "kr" to (listOf("Minjun", "Seojun", "Doyun", "Jiho", "Junseo", "Yejun", "Siwoo", "Jian", "Hyunwoo", "Jiwoo", "Seunghyun", "Donghyun", "Taehyun", "Sungmin", "Jaein", "Kyungmin", "Jongho", "Sangchul", "Youngho", "Jaeho", "Minho", "Jisung", "Heungmin", "Kangin", "Wooyoung", "Inbeom", "Jaesung", "Seungwoo", "Dongjun", "Hyunjun", "Minjae", "Seongjin", "Jaewoo", "Taemin", "Joonho", "Sangmin", "Kyuhyun", "Jongmin", "Hyunsoo", "Dongwoo") to listOf("Kim", "Lee", "Park", "Choi", "Jung", "Kang", "Cho", "Yoon", "Jang", "Lim", "Han", "Oh", "Seo", "Kwon", "Hwang", "Ahn", "Yang", "Song", "Hong", "Jeon", "Bae", "Moon", "Baek", "Nam", "Sim", "Ha", "Kwak", "Sung", "Cha", "Joo", "Woo", "Koo", "Na", "Jeon", "Min", "Yoo", "Jin", "Ji", "Eom", "Chae")),
        "cn" to (listOf("Wei", "Jie", "Lei", "Tao", "Chao", "Qiang", "Peng", "Bin", "Jun", "Feng", "Gang", "Hui", "Kai", "Bo", "Yang", "Dong", "Xiang", "Ming", "Hao", "Cheng", "Long", "Fei", "Xin", "Yu", "Chen", "Lin", "Hao", "Zhi", "Rui", "Kun", "Fan", "Hang", "Jian", "Kang", "Liang", "Nan", "Ping", "Qing", "Ran", "Shan") to listOf("Wang", "Li", "Zhang", "Liu", "Chen", "Yang", "Huang", "Zhou", "Wu", "Xu", "Sun", "Hu", "Zhu", "Gao", "Lin", "He", "Guo", "Ma", "Luo", "Liang", "Song", "Zheng", "Xie", "Han", "Tang", "Feng", "Yu", "Dong", "Xiao", "Cheng", "Cao", "Yuan", "Deng", "Xu", "Fu", "Shen", "Zeng", "Peng", "Lu", "Su")),
        "in" to (listOf("Aarav", "Vivaan", "Aditya", "Vihaan", "Arjun", "Sai", "Reyansh", "Krishna", "Ishaan", "Rohan", "Kabir", "Ananya", "Aadhya", "Myra", "Sara", "Ira", "Aarohi", "Navya", "Angel", "Pari", "Anika", "Rahul", "Rohit", "Suresh", "Rajesh", "Amit", "Sunil", "Anil", "Vijay", "Ajay", "Sanjay", "Deepak", "Manoj", "Ashok", "Ramesh", "Naresh", "Dinesh", "Mahesh", "Lokesh", "Yogesh") to listOf("Sharma", "Verma", "Gupta", "Malhotra", "Bhatia", "Saxena", "Mehta", "Kapoor", "Khanna", "Arora", "Chopra", "Malik", "Ahluwalia", "Bedi", "Chawla", "Dhawan", "Grover", "Kohli", "Oberoi", "Sethi", "Tandon", "Wadhwa", "Anand", "Bajaj", "Chadha", "Duggal", "Gulati", "Kakkar", "Luthra", "Madan", "Nagpal", "Puri", "Rana", "Sahni", "Talwar", "Uppal", "Vohra", "Walia", "Yadav", "Zutshi"))
    )
}
