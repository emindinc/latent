DateTime _date(dynamic v) =>
    DateTime.tryParse(v?.toString() ?? '')?.toLocal() ?? DateTime.now();

List<String> _strings(dynamic v) =>
    (v is List) ? v.map((e) => e.toString()).where((e) => e.isNotEmpty).toList() : const [];

String? _str(dynamic v) {
  final s = v?.toString().trim();
  return (s == null || s.isEmpty) ? null : s;
}

class Term {
  final String term;
  final String def;
  final String tr; // kısa Türkçe karşılık
  const Term(this.term, this.def, [this.tr = '']);

  static List<Term> listFrom(dynamic v) {
    if (v is! List) return const [];
    return v
        .whereType<Map>()
        .map((m) => Term(m['term']?.toString() ?? '', m['def']?.toString() ?? '', m['tr']?.toString() ?? ''))
        .where((t) => t.term.isNotEmpty && t.def.isNotEmpty)
        .toList();
  }
}

class NewsItem {
  final Map<String, dynamic> raw;
  final String id;
  final String title;
  final String? titleTr;
  final String url;
  final String source;
  final DateTime published;
  final List<String> tags;
  final double score;
  final String excerpt;
  final String? summary;
  final String? detail;
  final String? why;
  final List<Term> terms;
  final String? image;

  NewsItem.fromJson(this.raw)
      : id = raw['id'].toString(),
        title = raw['title']?.toString() ?? '',
        titleTr = _str(raw['title_tr']),
        url = raw['url']?.toString() ?? '',
        source = raw['source']?.toString() ?? '',
        published = _date(raw['published']),
        tags = _strings(raw['tags']),
        score = (raw['score'] as num?)?.toDouble() ?? 0,
        excerpt = raw['excerpt']?.toString() ?? '',
        summary = _str(raw['summary']),
        detail = _str(raw['detail']),
        why = _str(raw['why']),
        terms = Term.listFrom(raw['terms']),
        image = _str(raw['image']);

  String get displayTitle => titleTr ?? title;
  String get body => summary ?? excerpt;
  bool get isTranslated => titleTr != null && titleTr != title;
}

class Brief {
  final String hook;
  final List<String> bullets;
  final DateTime generatedAt;
  Brief.fromJson(Map m)
      : hook = m['hook']?.toString() ?? '',
        bullets = _strings(m['bullets']),
        generatedAt = _date(m['generated_at']);
}

class NewsFeed {
  final DateTime generatedAt;
  final Brief? brief;
  final List<NewsItem> items;
  NewsFeed.fromJson(Map<String, dynamic> m)
      : generatedAt = _date(m['generated_at']),
        brief = (m['brief'] is Map && (m['brief']['hook'] ?? '').toString().isNotEmpty)
            ? Brief.fromJson(m['brief'])
            : null,
        items = (m['items'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(NewsItem.fromJson)
            .toList();
}

class Paper {
  final Map<String, dynamic> raw;
  final String id;
  final String title;
  final List<String> authors;
  final String abstract;
  final DateTime published;
  final int upvotes;
  final String? github;
  final String source; // hf | arxiv
  final List<String> categories;
  final List<String> methods;
  final List<String> tags;
  final String url;
  final String pdf;
  final String hf;
  final double score;
  final String? tldr;
  final String? detail;
  final String? abstractTr;
  final String? why;
  final List<Term> terms;

  Paper.fromJson(this.raw)
      : id = raw['id'].toString(),
        title = raw['title']?.toString() ?? '',
        authors = _strings(raw['authors']),
        abstract = raw['abstract']?.toString() ?? '',
        published = _date(raw['published']),
        upvotes = (raw['upvotes'] as num?)?.toInt() ?? 0,
        github = _str(raw['github']),
        source = raw['source']?.toString() ?? 'arxiv',
        categories = _strings(raw['categories']),
        methods = _strings(raw['methods']),
        tags = _strings(raw['tags']),
        url = raw['url']?.toString() ?? '',
        pdf = raw['pdf']?.toString() ?? '',
        hf = raw['hf']?.toString() ?? '',
        score = (raw['score'] as num?)?.toDouble() ?? 0,
        tldr = _str(raw['tldr']),
        detail = _str(raw['detail']),
        abstractTr = _str(raw['abstract_tr']),
        why = _str(raw['why']),
        terms = Term.listFrom(raw['terms']);

  String get authorsShort {
    if (authors.isEmpty) return '';
    if (authors.length <= 2) return authors.join(', ');
    return '${authors.first} ve ${authors.length - 1} kişi';
  }
}

class PapersFeed {
  final DateTime generatedAt;
  final List<Paper> items;
  PapersFeed.fromJson(Map<String, dynamic> m)
      : generatedAt = _date(m['generated_at']),
        items = (m['items'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(Paper.fromJson)
            .toList();
}

/// Etiket kimlikleri -> Türkçe ad
const tagLabels = {
  'cv': 'Görüntü İşleme',
  'ai': 'Yapay Zeka',
  'chip': 'Çip',
  'hw': 'Donanım',
  'robot': 'Robotik',
  'research': 'Araştırma',
  'industry': 'Sektör',
};

/// Metot kimlikleri -> görünen ad (Faz 4'te detay sayfaları gelecek)
const methodLabels = {
  'convolution': 'Convolution',
  'attention': 'Attention',
  'vit': 'ViT',
  'resnet': 'ResNet',
  'unet': 'U-Net',
  'fpn': 'FPN',
  'yolo': 'YOLO',
  'detr': 'DETR',
  'nms': 'NMS',
  'iou': 'IoU',
  'sam': 'SAM',
  'diffusion': 'Diffusion',
  'flow-matching': 'Flow Matching',
  'vae': 'VAE',
  'gan': 'GAN',
  'nerf': 'NeRF',
  'gaussian-splatting': '3D Gaussian Splatting',
  'clip': 'CLIP',
  'contrastive': 'Contrastive Learning',
  'distillation': 'Distillation',
  'quantization': 'Quantization',
  'lora': 'LoRA',
  'moe': 'Mixture of Experts',
  'dino': 'DINO',
  'mamba': 'Mamba / SSM',
  'rl': 'Reinforcement Learning',
};
