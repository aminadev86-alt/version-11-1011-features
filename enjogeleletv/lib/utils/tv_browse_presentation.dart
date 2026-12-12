import 'package:enjogerere/model/sectionlistmodel.dart' as shelf;
import 'package:enjogerere/utils/constant.dart';

/// Collection posters may contain typography: never crop their only artwork.
class TvBrowsePresentation {
  final String image, description;
  final bool contain;
  const TvBrowsePresentation(this.image, this.description, this.contain);
  factory TvBrowsePresentation.forItem(shelf.Data item, int? rowType) {
    String first(List<String?> values) => values.firstWhere(
      (value) => value != null && value.trim().isNotEmpty, orElse: () => '')!;
    final collection = rowType == Constant.genresType || rowType == Constant.languageType;
    final wide = first([item.landscape, item.landscapeImg]);
    final image = first([wide, if(collection) item.image, item.thumbnail, item.portraitImg]);
    final kind = rowType == Constant.genresType ? 'category' : 'language';
    final key = '$kind:${item.id}:${(item.name ?? '').trim().toLowerCase()}';
    final editorial = collection ? _collectionDescriptions[key] ?? '' : '';
    return TvBrowsePresentation(image, first([item.description, editorial]), collection && wide.isEmpty);
  }
}

// Prepared in the archived poster-alignment handoff. ID and name must both match;
// API descriptions always win, and unknown collections never inherit old copy.
const _collectionDescriptions = <String, String> {
  "category:1:action": "High stakes. Fast moves. Explore stories that keep you on the edge of your seat.",
  "category:2:thriller": "Every clue raises the stakes. Follow stories where tension never lets go.",
  "category:3:science fiction": "Distant worlds. Bold ideas. Discover stories that imagine what comes next.",
  "category:4:drama": "Big emotions and life-changing choices. Find a story that feels close to home.",
  "category:5:sci-fi & fantasy": "From distant galaxies to enchanted worlds, discover somewhere extraordinary.",
  "category:6:mystery": "Follow the clues, question every answer, and enjoy the search for the truth.",
  "category:7:action & adventure": "Brave escapes and worlds worth exploring. Choose your next great adventure.",
  "category:8:crime": "Follow the evidence into stories of secrets, ambition, and the pursuit of justice.",
  "category:9:family": "Make room for a shared story. Discover entertainment to enjoy with the people you love.",
  "category:10:war & politics": "Explore stories of conflict, leadership, and the choices that shape lives.",
  "category:11:comedy": "A little chaos. A lighter mood. Find your next reason to smile.",
  "category:12:documentary": "Discover remarkable people, places, and perspectives through the documentary collection.",
  "category:13:animation": "Colourful journeys and unforgettable characters. Explore stories brought to life through animation.",
  "category:14:adventure": "Leave the ordinary behind. Follow stories of discovery, courage, and the open road.",
  "category:15:history": "Step into other times and explore stories inspired by the people and events that came before us.",
  "category:16:war": "Explore stories of conflict, sacrifice, and the human lives behind the battle lines.",
  "category:17:fantasy": "Enter imagined worlds of magic, mystery, and possibility. Your next escape starts here.",
  "category:18:music": "Let the music lead. Explore stories and entertainment shaped by sound.",
  "category:19:romance": "First encounters and second chances. Discover stories about connection and the search for love.",
  "category:20:horror": "Strange places. Unsettling secrets. Choose a story that sends a shiver down your spine.",
  "category:21:tv movie": "Make tonight a movie night. Explore the TV movie collection and find something to enjoy.",
  "category:22:western": "Wide-open landscapes and hard choices. Discover stories from the world of the Western.",
  "category:23:korean": "Explore the Korean collection and discover a new story to make your own.",
  "category:24:indian": "Explore the Indian collection, with stories to make you feel, wonder, and come back for more.",
  "category:25:china": "Explore the Chinese collection and find your next journey into another world.",
  "category:26:thailand": "Explore the Thai collection and settle into a story that takes you somewhere new.",
  "category:27:japan": "Explore the Japanese collection and discover your next memorable watch.",
  "category:28:phillipines": "Explore the Filipino collection and find a story worth spending time with.",
  "category:29:american": "Explore the American collection, from a familiar favourite to your next discovery.",
  "category:30:turkish": "Explore the Turkish collection and follow a story that draws you in.",
  "category:31:british": "Explore the British collection and find a new story for your next watch.",
  "category:32:soap": "Relationships, rivalries, and changing fortunes. Find your next ongoing drama.",
  "category:33:talk": "New voices and fresh perspectives. Explore the talk-show collection.",
  "language:7:vj junior": "Explore stories narrated by VJ Junior and find your next watch.",
  "language:8:vj ice p": "Explore stories narrated by VJ Ice P and find your next watch.",
  "language:9:vj emmy": "Explore stories narrated by VJ Emmy and find your next watch.",
  "language:10:vj moscow": "Explore stories narrated by VJ Moscow and find your next watch.",
  "language:11:vj ulio": "Explore stories narrated by VJ Ulio and find your next watch.",
  "language:12:vj soul": "Explore stories narrated by VJ Soul and find your next watch.",
  "language:13:vj heavy k": "Explore stories narrated by VJ Heavy K and find your next watch.",
  "language:14:vj kevo": "Explore stories narrated by VJ Kevo and find your next watch.",
  "language:15:vj bony": "Explore stories narrated by VJ Bony and find your next watch.",
  "language:16:vj neil": "Explore stories narrated by VJ Neil and find your next watch.",
  "language:17:vj jingo": "Explore stories narrated by VJ Jingo and find your next watch.",
  "language:18:vj shield": "Explore stories narrated by VJ Shield and find your next watch.",
  "language:19:vj mark": "Explore stories narrated by VJ mark and find your next watch.",
  "language:20:vj jovan": "Explore stories narrated by VJ Jovan and find your next watch.",
  "language:21:vj uncle t": "Explore stories narrated by VJ Uncle T and find your next watch.",
  "language:22:vj moscow": "Explore stories narrated by VJ Moscow and find your next watch.",
  "language:23:vj kali": "Explore stories narrated by VJ Kali and find your next watch.",
  "language:24:vj tony": "Explore stories narrated by VJ Tony and find your next watch.",
  "language:25:vj sammy": "Explore stories narrated by VJ Sammy and find your next watch.",
  "language:27:vj shao kan": "Explore stories narrated by VJ Shao Kan and find your next watch.",
  "language:28:vj muba": "Explore stories narrated by VJ Muba and find your next watch.",
  "language:29:vj martin k": "Explore stories narrated by VJ Martin K and find your next watch.",
  "language:30:vj cb": "Explore stories narrated by VJ CB and find your next watch.",
  "language:31:vj ham": "Explore stories narrated by VJ Ham and find your next watch.",
  "language:32:vj musa": "Explore stories narrated by VJ Musa and find your next watch.",
  "language:33:korean": "Explore the Korean collection and discover a new story to make your own.",
  "language:34:indian": "Explore the Indian collection, with stories to make you feel, wonder, and come back for more.",
  "language:35:vj son": "Explore stories narrated by VJ Son and find your next watch.",
  "language:36:luganda": "Explore entertainment in Luganda and find a story to settle into.",
  "language:37:vj jumper": "Explore stories narrated by VJ Jumper and find your next watch.",
  "language:38:vj ivo": "Explore stories narrated by VJ IVO and find your next watch.",
  "language:39:vj freddy": "Explore stories narrated by VJ Freddy and find your next watch.",
  "language:40:vj banks": "Explore stories narrated by VJ Banks and find your next watch.",
  "language:41:vj pax": "Explore stories narrated by VJ PAX and find your next watch.",
  "language:42:vj roniage": "Explore stories narrated by VJ RONIAGE and find your next watch.",
  "language:43:vj kamran": "Explore stories narrated by VJ Kamran and find your next watch.",
  "language:44:vj ks": "Explore stories narrated by VJ KS and find your next watch.",
  "language:45:vj ryan": "Explore stories narrated by VJ Ryan and find your next watch.",
  "language:46:vj phoenix": "Explore stories narrated by VJ Phoenix and find your next watch.",
  "language:47:vj light": "Explore stories narrated by VJ Light and find your next watch.",
  "language:48:vj baros": "Explore stories narrated by VJ Baros and find your next watch.",
  "language:49:vj little t": "Explore stories narrated by VJ Little T and find your next watch.",
  "language:50:vj eddy": "Explore stories narrated by VJ Eddy and find your next watch.",
  "language:51:vj nelly": "Explore stories narrated by VJ Nelly and find your next watch.",
  "language:52:vj isma k": "Explore stories narrated by VJ Isma K and find your next watch.",
  "language:53:vj k k": "Explore stories narrated by VJ K K and find your next watch.",
  "language:54:vj isma pro": "Explore stories narrated by VJ Isma Pro and find your next watch.",
  "language:55:vj aron": "Explore stories narrated by VJ Aron and find your next watch.",
  "language:56:vj mk kisule": "Explore stories narrated by VJ MK KISULE and find your next watch.",
  "language:57:vj yat": "Explore stories narrated by VJ YAT and find your next watch.",
  "language:58:vj kriss sweet": "Explore stories narrated by VJ KRISS SWEET and find your next watch.",
  "language:59:vj mox": "Explore stories narrated by VJ Mox and find your next watch.",
  "language:60:vj jimmy": "Explore stories narrated by VJ Jimmy and find your next watch.",
  "language:61:vj arafah": "Explore stories narrated by VJ Arafah and find your next watch.",
  "language:62:vj waza yo": "Explore stories narrated by VJ Waza Yo and find your next watch.",
  "language:63:vj kin": "Explore stories narrated by VJ Kin and find your next watch.",
  "language:64:vj mukiibi": "Explore stories narrated by VJ Mukiibi and find your next watch.",
  "language:65:vj hd": "Explore stories narrated by VJ HD and find your next watch.",
  "language:66:vj ashim": "Explore stories narrated by VJ Ashim and find your next watch.",
  "language:67:vj lance": "Explore stories narrated by VJ Lance and find your next watch.",
  "language:68:vj zaidi": "Explore stories narrated by VJ Zaidi and find your next watch.",
  "language:69:vj heavy q": "Explore stories narrated by VJ Heavy Q and find your next watch.",
  "language:70:vj cabs": "Explore stories narrated by VJ Cabs and find your next watch.",
  "language:72:vj kevin": "Explore stories narrated by VJ Kevin and find your next watch.",
  "language:73:vj dan dee": "Explore stories narrated by VJ Dan Dee and find your next watch.",
};
