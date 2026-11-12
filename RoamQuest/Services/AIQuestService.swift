//
//  AIQuestService.swift
//  RoamQuest
//
//  Created by Pedro Assunção.
//

import Foundation
import CoreLocation
import MapKit

enum AIQuestService {
    
    /// Generates location-aware quests from curated destinations or nearby MapKit landmarks.
    static func generateNearbyQuests(
        at coordinate: CLLocationCoordinate2D,
        locationName: String,
        cityName: String,
        category: QuestCategory = .all,
        customPrompt: String = "",
        generationNumber: Int = 0
    ) async -> [Quest] {
        let requestedCategory = category == .all
            ? categoryInferred(from: customPrompt) ?? .all
            : category

        let candidates = await generateCandidateQuests(
            at: coordinate,
            locationName: locationName,
            cityName: cityName,
            category: requestedCategory
        )

        let generated: [Quest]
        if requestedCategory == .all {
            generated = candidates
        } else {
            let matchingQuests = candidates.filter { $0.category == requestedCategory }
            generated = matchingQuests.isEmpty
                ? buildSmartProceduralQuests(
                    centerCoordinate: coordinate,
                    locationName: locationName,
                    cityName: cityName,
                    category: requestedCategory
                )
                : matchingQuests
        }

        return questVariations(from: generated, generationNumber: generationNumber)
    }

    private static func generateCandidateQuests(
        at coordinate: CLLocationCoordinate2D,
        locationName: String,
        cityName: String,
        category: QuestCategory
    ) async -> [Quest] {
        let cityLower = cityName.lowercased()
        let nameLower = locationName.lowercased()
        let lat = coordinate.latitude
        let lon = coordinate.longitude
        
        // 1. Leiria, Portugal (Exact real places: Castelo, Sé, Praça Rodrigues Lobo, Rio Lis)
        if cityLower.contains("leiria") || nameLower.contains("leiria") || (lat > 39.70 && lat < 39.80 && lon > -8.85 && lon < -8.75) {
            return leiriaQuests
        }
        
        // 2. Coimbra, Portugal
        if cityLower.contains("coimbra") || nameLower.contains("coimbra") || (lat > 40.18 && lat < 40.24 && lon > -8.45 && lon < -8.38) {
            return coimbraQuests
        }
        
        // 3. Sintra, Portugal
        if cityLower.contains("sintra") || nameLower.contains("sintra") || (lat > 38.76 && lat < 38.83 && lon > -9.42 && lon < -9.36) {
            return sintraQuests
        }
        
        // 4. Porto, Portugal
        if cityLower.contains("porto") || nameLower.contains("porto") || (lat > 41.13 && lat < 41.18 && lon > -8.65 && lon < -8.58) {
            return portoQuests
        }
        
        // 5. Paris, France
        if cityLower.contains("paris") || nameLower.contains("paris") || (lat > 48.80 && lat < 48.92 && lon > 2.20 && lon < 2.45) {
            return parisQuests
        }
        
        // 6. Rome, Italy
        if cityLower.contains("rome") || cityLower.contains("roma") || nameLower.contains("rome") || (lat > 41.85 && lat < 41.95 && lon > 12.42 && lon < 12.55) {
            return romeQuests
        }
        
        // 7. Barcelona, Spain
        if cityLower.contains("barcelona") || nameLower.contains("barcelona") || (lat > 41.35 && lat < 41.45 && lon > 2.10 && lon < 2.25) {
            return barcelonaQuests
        }
        
        // 8. London, United Kingdom
        if cityLower.contains("london") || nameLower.contains("london") || (lat > 51.48 && lat < 51.55 && lon > -0.15 && lon < -0.05) {
            return londonQuests
        }
        
        // 9. New York, USA
        if cityLower.contains("york") || cityLower.contains("manhattan") || nameLower.contains("york") || (lat > 40.68 && lat < 40.88 && lon > -74.05 && lon < -73.90) {
            return newYorkQuests
        }
        
        // 10. Tokyo, Japan
        if cityLower.contains("tokyo") || nameLower.contains("tokyo") || (lat > 35.60 && lat < 35.75 && lon > 139.65 && lon < 139.85) {
            return tokyoQuests
        }
        
        // 11. Dynamic MapKit POI Search for ANY Other Location on Earth
        let nearbyLandmarks = await fetchLocalLandmarks(near: coordinate)
        let cleanCity = cityName.components(separatedBy: ",").first?.trimmingCharacters(in: .whitespaces) ?? locationName
        
        if nearbyLandmarks.count >= 2 {
            return buildQuestsFromLandmarks(
                landmarks: nearbyLandmarks,
                centerCoordinate: coordinate,
                locationName: locationName,
                cityName: cleanCity,
                category: category
            )
        }
        
        // Fallback: Smart Procedural Synthesis around the exact coordinates
        return buildSmartProceduralQuests(
            centerCoordinate: coordinate,
            locationName: locationName,
            cityName: cleanCity,
            category: category
        )
    }
    
    // MARK: - LEIRIA, PORTUGAL (Verified Real Places)
    private static var leiriaQuests: [Quest] {
        [
            Quest(
                title: "O Castelo do Rei Dinis & Lendas Medievais",
                tagline: "Paço Real gótico, ruínas da Sé & vista sobre o Rio Lis",
                summary: "Explora o imponente Castelo de Leiria e o centro histórico medieval fundado por D. Afonso Henriques e embelezado pelo Rei Poeta D. Dinis e a Rainha Santa Isabel.",
                category: .historic,
                difficulty: .moderate,
                estimatedMinutes: 45,
                distanceMeters: 620,
                rewardXP: 380,
                badgeReward: "Guardião de Leiria",
                cityName: "Leiria, Portugal",
                steps: [
                    QuestStep(
                        stepNumber: 1,
                        title: "O Paço Real & Torre de Menagem",
                        locationName: "Castelo de Leiria",
                        clueDescription: "Sobe o outeiro rochoso até às arcadas góticas da galeria do Paço Real e encontra o brasão real português talhado em pedra.",
                        coordinate: CLLocationCoordinate2D(latitude: 39.7461, longitude: -8.8076),
                        category: "Castelo Medieval",
                        estimatedVisitTime: "45 mins"
                    ),
                    QuestStep(
                        stepNumber: 2,
                        title: "A Catedral Maneirista",
                        locationName: "Sé de Leiria",
                        clueDescription: "Desce a encosta até à Sé do século XVI e repara que a sua torre sineira ergue-se destacada no antigo baluarte.",
                        coordinate: CLLocationCoordinate2D(latitude: 39.7454, longitude: -8.8074),
                        category: "Sé Catedral",
                        estimatedVisitTime: "25 mins"
                    ),
                    QuestStep(
                        stepNumber: 3,
                        title: "O Coração da Cidade",
                        locationName: "Praça Rodrigues Lobo",
                        clueDescription: "Encontra a estátua de bronze do poeta Rodrigues Lobo e caminha sob as arcadas seiscentistas com vista para o castelo.",
                        coordinate: CLLocationCoordinate2D(latitude: 39.7441, longitude: -8.8073),
                        category: "Praça Histórica",
                        estimatedVisitTime: "20 mins"
                    )
                ],
                isRecommended: true,
                isAIGenerated: true
            ),
            Quest(
                title: "Trilho das Pontes & Margens do Lis",
                tagline: "Salgueiros-chorões, claustros de Santo Agostinho & miradouros",
                summary: "Um percurso cénico relaxante ao longo do Rio Lis descobrindo os museus, a arte ribeirinha e os miradouros que inspiraram a poesia leiriense.",
                category: .scenic,
                difficulty: .easy,
                estimatedMinutes: 35,
                distanceMeters: 550,
                rewardXP: 310,
                badgeReward: "Caminhante do Lis",
                cityName: "Leiria, Portugal",
                steps: [
                    QuestStep(
                        stepNumber: 1,
                        title: "A Travessia do Rio",
                        locationName: "Ponte Hintze Ribeiro & Rio Lis",
                        clueDescription: "Atravessa a ponte pedonal sobre o Lis e aprecia o reflexo do castelo nas águas calmas do rio.",
                        coordinate: CLLocationCoordinate2D(latitude: 39.7432, longitude: -8.8055),
                        category: "Passeio Ribeirinho",
                        estimatedVisitTime: "15 mins"
                    ),
                    QuestStep(
                        stepNumber: 2,
                        title: "O Claustro de Santo Agostinho",
                        locationName: "Museu de Leiria",
                        clueDescription: "Visita o antigo convento barroco onde repousam milénios de história e achados arqueológicos do vale do Lis.",
                        coordinate: CLLocationCoordinate2D(latitude: 39.7465, longitude: -8.8038),
                        category: "Museu de História & Arte",
                        estimatedVisitTime: "30 mins"
                    )
                ],
                isRecommended: true,
                isAIGenerated: true
            )
        ]
    }
    
    // MARK: - COIMBRA, PORTUGAL (Verified Real Places)
    private static var coimbraQuests: [Quest] {
        [
            Quest(
                title: "Segredos da Alta Universitária & Capa Negra",
                tagline: "Biblioteca Joanina, Torre da Cabra & Sé Velha",
                summary: "Sobe a emblemática Colina da Sabedoria e descobre uma das universidades mais antigas do mundo, os seus morcegos bibliotecários e a Sé românica.",
                category: .culture,
                difficulty: .moderate,
                estimatedMinutes: 45,
                distanceMeters: 650,
                rewardXP: 370,
                badgeReward: "Doutor de Coimbra",
                cityName: "Coimbra, Portugal",
                steps: [
                    QuestStep(
                        stepNumber: 1,
                        title: "O Paço das Escolas",
                        locationName: "Universidade de Coimbra & Biblioteca Joanina",
                        clueDescription: "Entra no pátio monumental e observa o portal dourado barroco que guarda 60 mil livros antigos.",
                        coordinate: CLLocationCoordinate2D(latitude: 40.2075, longitude: -8.4261),
                        category: "Património Mundial UNESCO",
                        estimatedVisitTime: "45 mins"
                    ),
                    QuestStep(
                        stepNumber: 2,
                        title: "A Fortaleza Românica",
                        locationName: "Sé Velha de Coimbra",
                        clueDescription: "Desce a Quebra-Costas e admira a fachada fortificada com ameias que coroou os primeiros reis de Portugal.",
                        coordinate: CLLocationCoordinate2D(latitude: 40.2088, longitude: -8.4278),
                        category: "Catedral Românica",
                        estimatedVisitTime: "30 mins"
                    )
                ],
                isRecommended: true,
                isAIGenerated: true
            )
        ]
    }
    
    // MARK: - SINTRA, PORTUGAL (Verified Real Places)
    private static var sintraQuests: [Quest] {
        [
            Quest(
                title: "O Nevoeiro Místico da Serra de Sintra",
                tagline: "Palácio da Pena, muralhas mouriscas & Poço Iniciático",
                summary: "Desvenda os recantos mágicos da Serra de Sintra, onde palácios de conto de fadas e poços subterrâneos desafiam a imaginação.",
                category: .scenic,
                difficulty: .moderate,
                estimatedMinutes: 50,
                distanceMeters: 750,
                rewardXP: 400,
                badgeReward: "Explorador da Neblina",
                cityName: "Sintra, Portugal",
                steps: [
                    QuestStep(
                        stepNumber: 1,
                        title: "O Sonho Romântico",
                        locationName: "Palácio Nacional da Pena",
                        clueDescription: "Procura a figura esculpida do Tritão no pórtico alegórico entre as muralhas vermelhas e amarelas.",
                        coordinate: CLLocationCoordinate2D(latitude: 38.7876, longitude: -9.3906),
                        category: "Palácio Real",
                        estimatedVisitTime: "60 mins"
                    ),
                    QuestStep(
                        stepNumber: 2,
                        title: "As Muralhas dos Séculos",
                        locationName: "Castelo dos Mouros",
                        clueDescription: "Caminha pelas ameias do século X e desfruta da vista vertiginosa até ao Oceano Atlântico.",
                        coordinate: CLLocationCoordinate2D(latitude: 38.7926, longitude: -9.3893),
                        category: "Fortaleza Militar",
                        estimatedVisitTime: "40 mins"
                    )
                ],
                isRecommended: true,
                isAIGenerated: true
            )
        ]
    }
    
    // MARK: - PORTO, PORTUGAL (Verified Real Places)
    private static var portoQuests: [Quest] {
        [
            Quest(
                title: "The Alchemist of the Douro",
                tagline: "Baroque bell towers, secret wine cellars & iron bridges",
                summary: "Follow the clues of 18th-century merchants through granite alleys, historic viewpoints, and the grand riverfront where Port wine rabelo boats dock.",
                category: .historic,
                difficulty: .moderate,
                estimatedMinutes: 45,
                distanceMeters: 680,
                rewardXP: 380,
                badgeReward: "Douro Alchemist",
                cityName: "Porto, Portugal",
                steps: [
                    QuestStep(
                        stepNumber: 1,
                        title: "The Granite Sentinel",
                        locationName: "Torre dos Clérigos",
                        clueDescription: "Look up at the 75-meter Baroque tower that guided incoming ships over the sandbars of the Douro.",
                        coordinate: CLLocationCoordinate2D(latitude: 41.1458, longitude: -8.6143),
                        category: "Baroque Tower",
                        estimatedVisitTime: "30 mins"
                    ),
                    QuestStep(
                        stepNumber: 2,
                        title: "The Cathedral Battlements",
                        locationName: "Sé do Porto (Cathedral)",
                        clueDescription: "Stand in the fortified cathedral terrace overlooking the sea of terracotta roofs and find the pelourinho pillar.",
                        coordinate: CLLocationCoordinate2D(latitude: 41.1428, longitude: -8.6111),
                        category: "Fortified Cathedral",
                        estimatedVisitTime: "25 mins"
                    ),
                    QuestStep(
                        stepNumber: 3,
                        title: "Arches of Iron & River Song",
                        locationName: "Cais da Ribeira & Ponte Luís I",
                        clueDescription: "Walk along the colorful riverside promenade and spot the double-deck iron bridge designed by Eiffel's partner.",
                        coordinate: CLLocationCoordinate2D(latitude: 41.1408, longitude: -8.6133),
                        category: "Riverfront & Iron Bridge",
                        estimatedVisitTime: "30 mins"
                    )
                ],
                isRecommended: true,
                isAIGenerated: true
            ),
            Quest(
                title: "Tales of Tile & Bookcraft",
                tagline: "20,000 blue azulejos and the world's most magical bookstore",
                summary: "Uncover Porto's literary soul, stepping through grand railway tile murals and historic bookbinderies that inspired world literature.",
                category: .culture,
                difficulty: .easy,
                estimatedMinutes: 35,
                distanceMeters: 450,
                rewardXP: 300,
                badgeReward: "Porto Literati",
                cityName: "Porto, Portugal",
                steps: [
                    QuestStep(
                        stepNumber: 1,
                        title: "The Chronicle in Azulejos",
                        locationName: "Estação de São Bento",
                        clueDescription: "Enter the grand station vestibule and locate the tile panel depicting the royal arrival of King João I.",
                        coordinate: CLLocationCoordinate2D(latitude: 41.1455, longitude: -8.6106),
                        category: "Historic Station",
                        estimatedVisitTime: "20 mins"
                    ),
                    QuestStep(
                        stepNumber: 2,
                        title: "The Crimson Staircase",
                        locationName: "Livraria Lello",
                        clueDescription: "Admire the Neo-Gothic facade and carved stained glass ceiling inscribed with the motto 'Decus in Labore'.",
                        coordinate: CLLocationCoordinate2D(latitude: 41.1468, longitude: -8.6149),
                        category: "Historic Bookstore",
                        estimatedVisitTime: "30 mins"
                    )
                ],
                isRecommended: true,
                isAIGenerated: true
            )
        ]
    }
    
    // MARK: - PARIS, FRANCE
    private static var parisQuests: [Quest] {
        [
            Quest(
                title: "Secrets of the Seine & The Iron Lady",
                tagline: "Steel latticework, royal gardens & riverside bridges",
                summary: "Walk in the shadows of the Eiffel Tower, discovering hidden military pavilions, film locations on Pont de Bir-Hakeim, and the serene Seine riverbanks.",
                category: .scenic,
                difficulty: .easy,
                estimatedMinutes: 40,
                distanceMeters: 750,
                rewardXP: 350,
                badgeReward: "Parisian Flâneur",
                cityName: "Paris, France",
                steps: [
                    QuestStep(
                        stepNumber: 1,
                        title: "The Iron Canopy",
                        locationName: "Champ de Mars (Tour Eiffel)",
                        clueDescription: "Stand beneath the southern pillar and look directly through the 300-meter iron lace toward the École Militaire.",
                        coordinate: CLLocationCoordinate2D(latitude: 48.8584, longitude: 2.2945),
                        category: "Monument",
                        estimatedVisitTime: "45 mins"
                    ),
                    QuestStep(
                        stepNumber: 2,
                        title: "The Bridge of Reflections",
                        locationName: "Pont de Bir-Hakeim",
                        clueDescription: "Walk under the curved steel arches framing the river and locate the bronze equestrian statue of France Reborn.",
                        coordinate: CLLocationCoordinate2D(latitude: 48.8557, longitude: 2.2876),
                        category: "Historic Bridge",
                        estimatedVisitTime: "20 mins"
                    )
                ],
                isRecommended: true,
                isAIGenerated: true
            )
        ]
    }
    
    // MARK: - ROME, ITALY
    private static var romeQuests: [Quest] {
        [
            Quest(
                title: "Gladiators & Imperial Triumphs",
                tagline: "Travertine arches, triumphal chariots & senate ruins",
                summary: "Step directly into the center of the Roman Empire. Uncover gladiatorial secrets, ancient triumphal arches, and the sacred flame of Vesta.",
                category: .historic,
                difficulty: .moderate,
                estimatedMinutes: 45,
                distanceMeters: 650,
                rewardXP: 360,
                badgeReward: "Centurion Explorer",
                cityName: "Rome, Italy",
                steps: [
                    QuestStep(
                        stepNumber: 1,
                        title: "The Flavian Colossus",
                        locationName: "Colosseum (Amphitheatrum Flavium)",
                        clueDescription: "Stand before the monumental outer arches and look for the original Roman numerals carved above the entrance gates.",
                        coordinate: CLLocationCoordinate2D(latitude: 41.8902, longitude: 12.4922),
                        category: "Ancient Amphitheatre",
                        estimatedVisitTime: "60 mins"
                    ),
                    QuestStep(
                        stepNumber: 2,
                        title: "The Emperor's Arch",
                        locationName: "Arch of Constantine",
                        clueDescription: "Observe the three monumental arches adorned with marble medallions celebrating victory at the Milvian Bridge.",
                        coordinate: CLLocationCoordinate2D(latitude: 41.8898, longitude: 12.4914),
                        category: "Triumphal Arch",
                        estimatedVisitTime: "20 mins"
                    )
                ],
                isRecommended: true,
                isAIGenerated: true
            )
        ]
    }
    
    // MARK: - BARCELONA, SPAIN
    private static var barcelonaQuests: [Quest] {
        [
            Quest(
                title: "Gaudí's Dreamscape & The Stone Forest",
                tagline: "Stone turtles, ceramic dragons & soaring spires",
                summary: "Embark on an architectural quest through Antoni Gaudí's most breathtaking masterpieces, decoding nature-inspired symbols hidden in stone.",
                category: .culture,
                difficulty: .moderate,
                estimatedMinutes: 50,
                distanceMeters: 800,
                rewardXP: 390,
                badgeReward: "Modernisme Master",
                cityName: "Barcelona, Spain",
                steps: [
                    QuestStep(
                        stepNumber: 1,
                        title: "The Nativity Facade",
                        locationName: "Basílica de la Sagrada Família",
                        clueDescription: "Find the carved sea turtle and land tortoise holding up the stone tree pillars at the entrance portal.",
                        coordinate: CLLocationCoordinate2D(latitude: 41.4036, longitude: 2.1744),
                        category: "Basilica & UNESCO Site",
                        estimatedVisitTime: "60 mins"
                    ),
                    QuestStep(
                        stepNumber: 2,
                        title: "The Dragon's Ceramic Spine",
                        locationName: "Casa Batlló",
                        clueDescription: "Look at the roofline shaped like the back of a shimmering dragon, with the sword of Saint George piercing its crest.",
                        coordinate: CLLocationCoordinate2D(latitude: 41.3917, longitude: 2.1649),
                        category: "Modernist Masterpiece",
                        estimatedVisitTime: "40 mins"
                    )
                ],
                isRecommended: true,
                isAIGenerated: true
            )
        ]
    }
    
    // MARK: - LONDON, UK
    private static var londonQuests: [Quest] {
        [
            Quest(
                title: "The Royal Ravens & River Fortress",
                tagline: "Victorian bascule towers, medieval moats & royal jewels",
                summary: "Walk along the historic Thames, discovering the fortress that protected the Crown for nearly a thousand years and the world's most famous suspension bridge.",
                category: .historic,
                difficulty: .easy,
                estimatedMinutes: 40,
                distanceMeters: 600,
                rewardXP: 340,
                badgeReward: "Thames Watchman",
                cityName: "London, UK",
                steps: [
                    QuestStep(
                        stepNumber: 1,
                        title: "The Glass Skywalk",
                        locationName: "Tower Bridge",
                        clueDescription: "Cross the neo-Gothic towers and watch the historic shipping traffic on the Thames.",
                        coordinate: CLLocationCoordinate2D(latitude: 51.5055, longitude: -0.0754),
                        category: "Historic Bridge",
                        estimatedVisitTime: "30 mins"
                    ),
                    QuestStep(
                        stepNumber: 2,
                        title: "The Medieval Keep",
                        locationName: "Tower of London",
                        clueDescription: "Spot the White Tower built by William the Conqueror and the legendary ravens of the South Lawn.",
                        coordinate: CLLocationCoordinate2D(latitude: 51.5081, longitude: -0.0759),
                        category: "Royal Fortress",
                        estimatedVisitTime: "60 mins"
                    )
                ],
                isRecommended: true,
                isAIGenerated: true
            )
        ]
    }
    
    // MARK: - NEW YORK, USA
    private static var newYorkQuests: [Quest] {
        [
            Quest(
                title: "The Emerald Oasis of Manhattan",
                tagline: "Gothic terrace, arches & Central Park lake",
                summary: "Wander through Manhattan's grand green refuge, discovering Victorian stone terraces, shaded pergolas, and serene lake vistas.",
                category: .scenic,
                difficulty: .easy,
                estimatedMinutes: 40,
                distanceMeters: 680,
                rewardXP: 350,
                badgeReward: "Gotham Nomad",
                cityName: "New York, USA",
                steps: [
                    QuestStep(
                        stepNumber: 1,
                        title: "The Angel of the Waters",
                        locationName: "Bethesda Terrace & Fountain",
                        clueDescription: "Find the neoclassical fountain crowned by the winged angel blessing the waters of Central Park.",
                        coordinate: CLLocationCoordinate2D(latitude: 40.7738, longitude: -73.9708),
                        category: "Historic Terrace & Fountain",
                        estimatedVisitTime: "25 mins"
                    ),
                    QuestStep(
                        stepNumber: 2,
                        title: "The Cast-Iron Span",
                        locationName: "Bow Bridge",
                        clueDescription: "Cross the graceful cast-iron bridge framing the reflection of the Dakota apartments in the lake.",
                        coordinate: CLLocationCoordinate2D(latitude: 40.7758, longitude: -73.9719),
                        category: "Cast-Iron Bridge",
                        estimatedVisitTime: "20 mins"
                    )
                ],
                isRecommended: true,
                isAIGenerated: true
            )
        ]
    }
    
    // MARK: - TOKYO, JAPAN
    private static var tokyoQuests: [Quest] {
        [
            Quest(
                title: "Neon Alleys & Ancient Shrines",
                tagline: "Red torii gates, cedar incense & lantern-lit streets",
                summary: "Experience Tokyo's spellbinding harmony between ultra-modern urban pulse and centuries-old spiritual sanctuaries.",
                category: .culture,
                difficulty: .moderate,
                estimatedMinutes: 45,
                distanceMeters: 700,
                rewardXP: 370,
                badgeReward: "Edo Navigator",
                cityName: "Tokyo, Japan",
                steps: [
                    QuestStep(
                        stepNumber: 1,
                        title: "The Giant Red Lantern",
                        locationName: "Sensō-ji Kaminarimon Gate",
                        clueDescription: "Stand beneath the monumental 700-kilogram red lantern flanked by the gods of wind and thunder.",
                        coordinate: CLLocationCoordinate2D(latitude: 35.7111, longitude: 139.7963),
                        category: "Historic Buddhist Gate",
                        estimatedVisitTime: "20 mins"
                    ),
                    QuestStep(
                        stepNumber: 2,
                        title: "The Five-Story Pagoda",
                        locationName: "Sensō-ji Pagoda & Incense Burner",
                        clueDescription: "Wave the fragrant incense smoke over yourself for good health before stepping onto the temple grounds.",
                        coordinate: CLLocationCoordinate2D(latitude: 35.7148, longitude: 139.7967),
                        category: "Sacred Temple Pagoda",
                        estimatedVisitTime: "30 mins"
                    )
                ],
                isRecommended: true,
                isAIGenerated: true
            )
        ]
    }
    
    // MARK: - MapKit Dynamic Local POI Discovery for ANY Other Location
    private static func fetchLocalLandmarks(near coordinate: CLLocationCoordinate2D) async -> [MKMapItem] {
        // Run targeted individual category queries to get genuine points of interest
        let searchTerms = ["monument", "castle", "castelo", "museum", "museu", "church", "igreja", "viewpoint", "miradouro"]
        var items: [MKMapItem] = []
        var seenNames = Set<String>()
        
        for term in searchTerms.prefix(4) {
            let request = MKLocalSearch.Request()
            request.naturalLanguageQuery = term
            request.region = MKCoordinateRegion(
                center: coordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.03, longitudeDelta: 0.03)
            )
            
            let search = MKLocalSearch(request: request)
            if let response = try? await search.start() {
                for item in response.mapItems {
                    if let name = item.name, !seenNames.contains(name), !name.isEmpty {
                        seenNames.insert(name)
                        items.append(item)
                    }
                }
            }
            if items.count >= 4 { break }
        }
        
        return items
    }
    
    private static func buildQuestsFromLandmarks(
        landmarks: [MKMapItem],
        centerCoordinate: CLLocationCoordinate2D,
        locationName: String,
        cityName: String,
        category: QuestCategory
    ) -> [Quest] {
        var quests: [Quest] = []
        let group1 = Array(landmarks.prefix(3))
        let group2 = Array(landmarks.dropFirst(2).prefix(2))
        
        if !group1.isEmpty {
            var steps: [QuestStep] = []
            for (idx, item) in group1.enumerated() {
                let name = item.name ?? "Checkpoint \(idx + 1)"
                steps.append(
                    QuestStep(
                        stepNumber: idx + 1,
                        title: "Explore \(name)",
                        locationName: name,
                        clueDescription: "Locate this historic place in \(cityName) and notice its unique architectural craftsmanship.",
                        coordinate: item.location.coordinate,
                        category: "Local Landmark",
                        estimatedVisitTime: "25 mins"
                    )
                )
            }
            
            let primary = group1.first?.name ?? locationName
            let q1 = Quest(
                title: "Chronicles of \(primary)",
                tagline: "Uncover the heritage and local legends of \(cityName)",
                summary: "An AI-crafted expedition connecting real landmarks in \(cityName). Follow the path from \(primary) and decipher historical clues.",
                category: category == .all ? .historic : category,
                difficulty: .moderate,
                estimatedMinutes: 35 + (steps.count * 8),
                distanceMeters: max(400, steps.count * 220),
                rewardXP: 300 + (steps.count * 30),
                badgeReward: "\(cityName) Trailblazer",
                cityName: cityName,
                steps: steps,
                isRecommended: true,
                isAIGenerated: true
            )
            quests.append(q1)
        }
        
        let secondaryList = !group2.isEmpty ? group2 : Array(landmarks.reversed().prefix(2))
        if !secondaryList.isEmpty {
            var steps: [QuestStep] = []
            for (idx, item) in secondaryList.enumerated() {
                let name = item.name ?? "Scenic Point \(idx + 1)"
                steps.append(
                    QuestStep(
                        stepNumber: idx + 1,
                        title: "Vantage at \(name)",
                        locationName: name,
                        clueDescription: "Reach this atmospheric place and discover an unforgettable perspective of the neighborhood.",
                        coordinate: item.location.coordinate,
                        category: "Scenic Point",
                        estimatedVisitTime: "20 mins"
                    )
                )
            }
            
            let q2 = Quest(
                title: "\(cityName) Vantage Points & Alleys",
                tagline: "Atmospheric angles and local culture",
                summary: "An AI synthesized exploration uncovering scenic vantage points and beloved neighborhood corners.",
                category: category == .all ? .scenic : category,
                difficulty: .easy,
                estimatedMinutes: 30,
                distanceMeters: 480,
                rewardXP: 290,
                badgeReward: "\(cityName) Nomad",
                cityName: cityName,
                steps: steps,
                isRecommended: true,
                isAIGenerated: true
            )
            quests.append(q2)
        }
        
        return quests
    }
    
    private static func buildSmartProceduralQuests(
        centerCoordinate: CLLocationCoordinate2D,
        locationName: String,
        cityName: String,
        category: QuestCategory
    ) -> [Quest] {
        let lat = centerCoordinate.latitude
        let lon = centerCoordinate.longitude
        
        return [
            Quest(
                title: "The Secrets of \(locationName)",
                tagline: "Explore the historic heart and avenues of \(cityName)",
                summary: "An AI-synthesized walking expedition starting directly at \(locationName). Observe the neighborhood's unique architectural details and plazas.",
                category: category == .all ? .historic : category,
                difficulty: .easy,
                estimatedMinutes: 30,
                distanceMeters: 450,
                rewardXP: 290,
                badgeReward: "\(cityName) Pioneer",
                cityName: cityName,
                steps: [
                    QuestStep(
                        stepNumber: 1,
                        title: "\(locationName) Gateway",
                        locationName: "\(locationName) Historic Center",
                        clueDescription: "Locate the primary entrance or historic landmark marker of \(locationName).",
                        coordinate: CLLocationCoordinate2D(latitude: lat + 0.0010, longitude: lon + 0.0008),
                        category: "Historic Point",
                        estimatedVisitTime: "20 mins"
                    ),
                    QuestStep(
                        stepNumber: 2,
                        title: "\(cityName) Heritage Walk",
                        locationName: "\(locationName) Plaza",
                        clueDescription: "Follow the boulevard or walkway toward the public square and find the local monument plaque.",
                        coordinate: CLLocationCoordinate2D(latitude: lat + 0.0022, longitude: lon - 0.0012),
                        category: "Public Square",
                        estimatedVisitTime: "20 mins"
                    )
                ],
                isRecommended: true,
                isAIGenerated: true
            )
        ]
    }

    private static func questVariations(
        from quests: [Quest],
        generationNumber: Int
    ) -> [Quest] {
        guard generationNumber > 0 else { return quests }

        let routeLabels = [
            "Discovery Route",
            "Local Perspective",
            "Hidden Corners",
            "Golden Hour Walk",
            "Story Trail"
        ]
        let routeLabel = routeLabels[(generationNumber - 1) % routeLabels.count]

        return quests.map { quest in
            Quest(
                title: "\(routeLabel) \(generationNumber): \(quest.title)",
                tagline: quest.tagline,
                summary: quest.summary,
                category: quest.category,
                difficulty: quest.difficulty,
                estimatedMinutes: quest.estimatedMinutes,
                distanceMeters: quest.distanceMeters,
                rewardXP: quest.rewardXP,
                badgeReward: quest.badgeReward,
                cityName: quest.cityName,
                steps: quest.steps,
                isRecommended: quest.isRecommended,
                isAIGenerated: true
            )
        }
    }

    private static func categoryInferred(from prompt: String) -> QuestCategory? {
        let text = prompt.localizedLowercase
        guard !text.isEmpty else { return nil }

        if text.contains("food") || text.contains("eat") || text.contains("café") || text.contains("restaurant") {
            return .food
        }
        if text.contains("art") || text.contains("museum") || text.contains("culture") || text.contains("music") {
            return .culture
        }
        if text.contains("view") || text.contains("scenic") || text.contains("sunset") || text.contains("nature") {
            return .scenic
        }
        if text.contains("history") || text.contains("historic") || text.contains("castle") || text.contains("heritage") {
            return .historic
        }
        if text.contains("hidden") || text.contains("secret") || text.contains("local") {
            return .secret
        }
        return nil
    }
}
