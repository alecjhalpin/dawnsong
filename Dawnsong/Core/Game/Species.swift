import Foundation

struct Species: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let latin: String
    let note: String
}

extension Species {
    static let all: [Species] = [
        .init(id: "robin", name: "American Robin", latin: "Turdus migratorius",
              note: "Often one of the first voices of the morning, sometimes singing well before sunrise."),
        .init(id: "chickadee", name: "Black-capped Chickadee", latin: "Poecile atricapillus",
              note: "The more “dee” notes in its call, the bigger the threat it has spotted."),
        .init(id: "cardinal", name: "Northern Cardinal", latin: "Cardinalis cardinalis",
              note: "Females sing too, which is unusual among North American songbirds."),
        .init(id: "goldfinch", name: "American Goldfinch", latin: "Spinus tristis",
              note: "Waits until midsummer to nest, when thistles have gone to seed."),
        .init(id: "waxwing", name: "Cedar Waxwing", latin: "Bombycilla cedrorum",
              note: "Perched flocks sometimes pass a berry down the line until one bird eats it."),
        .init(id: "oriole", name: "Baltimore Oriole", latin: "Icterus galbula",
              note: "Weaves a hanging, sock-shaped nest high in the trees."),
        .init(id: "bluejay", name: "Blue Jay", latin: "Cyanocitta cristata",
              note: "Can do a convincing impression of a Red-shouldered Hawk."),
        .init(id: "downy", name: "Downy Woodpecker", latin: "Dryobates pubescens",
              note: "The smallest woodpecker in North America."),
        .init(id: "nuthatch", name: "White-breasted Nuthatch", latin: "Sitta carolinensis",
              note: "Walks headfirst down tree trunks, finding food that climbing birds miss."),
        .init(id: "redwing", name: "Red-winged Blackbird", latin: "Agelaius phoeniceus",
              note: "Males flare their red shoulder patches as they sing to hold a territory."),
        .init(id: "kingfisher", name: "Belted Kingfisher", latin: "Megaceryle alcyon",
              note: "Nests at the end of a tunnel it digs into an earthen bank."),
        .init(id: "yellowthroat", name: "Common Yellowthroat", latin: "Geothlypis trichas",
              note: "Birders write its song as “witchety-witchety-witchety.”"),
        .init(id: "bluebird", name: "Eastern Bluebird", latin: "Sialia sialis",
              note: "Nest boxes put up by volunteers helped its numbers recover."),
        .init(id: "swallow", name: "Barn Swallow", latin: "Hirundo rustica",
              note: "Builds its cup-shaped nest from hundreds of pellets of mud."),
        .init(id: "indigo", name: "Indigo Bunting", latin: "Passerina cyanea",
              note: "Has no blue pigment. The color comes from how its feathers scatter light."),
        .init(id: "junco", name: "Dark-eyed Junco", latin: "Junco hyemalis",
              note: "Nicknamed the snowbird, because it reaches many feeders with the first cold weather."),
        .init(id: "titmouse", name: "Tufted Titmouse", latin: "Baeolophus bicolor",
              note: "Lines its nest with hair, sometimes plucked straight from a living animal."),
        .init(id: "tanager", name: "Scarlet Tanager", latin: "Piranga olivacea",
              note: "After breeding, the male trades his scarlet feathers for olive-yellow ones."),
        .init(id: "vermilion", name: "Vermilion Flycatcher", latin: "Pyrocephalus rubinus",
              note: "A courting male may bring his mate a showy insect, such as a butterfly."),
        .init(id: "cactuswren", name: "Cactus Wren", latin: "Campylorhynchus brunneicapillus",
              note: "The largest wren in the United States, and the state bird of Arizona."),
        .init(id: "verdin", name: "Verdin", latin: "Auriparus flaviceps",
              note: "Builds round, thorny nests, including extra ones just for sleeping."),
        .init(id: "painted", name: "Painted Bunting", latin: "Passerina ciris",
              note: "Also called the nonpareil, French for “without equal.”"),
        .init(id: "hummingbird", name: "Ruby-throated Hummingbird", latin: "Archilochus colubris",
              note: "Beats its wings about 50 times every second."),
        .init(id: "woodthrush", name: "Wood Thrush", latin: "Hylocichla mustelina",
              note: "Its two-sided voice box lets it sing two notes at once."),
        .init(id: "eurorobin", name: "European Robin", latin: "Erithacus rubecula",
              note: "Sings through the winter, and sometimes at night beside street lamps."),
        .init(id: "bluetit", name: "Eurasian Blue Tit", latin: "Cyanistes caeruleus",
              note: "Its cap reflects ultraviolet light that other blue tits can see."),
        .init(id: "bullfinch", name: "Eurasian Bullfinch", latin: "Pyrrhula pyrrhula",
              note: "Its own song is soft and easily missed, yet tame birds have learned to whistle tunes."),
    ]
    static let byID = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })

    /// Birds that arrive after solving this many daily puzzles.
    static let visitors: [(species: String, dailies: Int)] = [("eurorobin", 5), ("bluetit", 20), ("bullfinch", 50)]
}

struct Habitat: Identifiable, Hashable, Sendable {
    let id: Int
    let name: String
    let tagline: String
    let species: [String]
    let isFree: Bool

    static let levelCount = 45
    /// Levels solved in a habitat before its first, second and third bird join the life list.
    static let milestones = [5, 20, 45]

    static let all: [Habitat] = [
        .init(id: 0, name: "Backyard", tagline: "One bird per row, column and tree", species: ["robin", "chickadee", "cardinal"], isFree: true),
        .init(id: 1, name: "Orchard", tagline: "Bigger branches, more birds", species: ["goldfinch", "waxwing", "oriole"], isFree: true),
        .init(id: 2, name: "Woodland", tagline: "New: listening posts", species: ["bluejay", "downy", "nuthatch"], isFree: true),
        .init(id: 3, name: "Marsh", tagline: "Listen closely in the reeds", species: ["redwing", "kingfisher", "yellowthroat"], isFree: false),
        .init(id: 4, name: "Meadow", tagline: "New: duets", species: ["bluebird", "swallow", "indigo"], isFree: false),
        .init(id: 5, name: "Pine Ridge", tagline: "Posts and duets together", species: ["junco", "titmouse", "tanager"], isFree: false),
        .init(id: 6, name: "Desert", tagline: "Wide open and tricky", species: ["vermilion", "cactuswren", "verdin"], isFree: false),
        .init(id: 7, name: "High Canopy", tagline: "The fiercest boards", species: ["painted", "hummingbird", "woodthrush"], isFree: false),
    ]
}
