"""Latent veri kaynakları ve etiketleme kuralları.

Yeni kaynak eklemek için NEWS_FEEDS listesine bir satır eklemen yeterli.
- weight : kaynağın önem katsayısı (sıralamada kullanılır)
- filter : True ise sadece etiket kurallarına uyan (AI/çip/donanım...) haberler alınır
- tags   : hiçbir etiket eşleşmezse varsayılan olarak verilecek etiketler
"""
import re

NEWS_FEEDS = [
    # --- Yapay zeka odaklı ---
    {"name": "MIT Tech Review", "url": "https://www.technologyreview.com/topic/artificial-intelligence/feed", "weight": 1.3, "tags": ["ai"]},
    {"name": "IEEE Spectrum AI", "url": "https://spectrum.ieee.org/feeds/topic/artificial-intelligence.rss", "weight": 1.3, "tags": ["ai"]},
    {"name": "The Verge AI", "url": "https://www.theverge.com/rss/ai-artificial-intelligence/index.xml", "weight": 1.0, "tags": ["ai"]},
    {"name": "Ars Technica AI", "url": "https://arstechnica.com/ai/feed/", "weight": 1.1, "tags": ["ai"]},
    {"name": "TechCrunch AI", "url": "https://techcrunch.com/category/artificial-intelligence/feed/", "weight": 0.9, "tags": ["ai"]},
    {"name": "The Decoder", "url": "https://the-decoder.com/feed/", "weight": 1.0, "tags": ["ai"]},
    {"name": "VentureBeat AI", "url": "https://venturebeat.com/category/ai/feed/", "weight": 0.8, "tags": ["ai"]},
    # --- Laboratuvar / şirket blogları ---
    {"name": "Google DeepMind", "url": "https://deepmind.google/blog/rss.xml", "weight": 1.5, "tags": ["ai", "research"]},
    {"name": "Google Research", "url": "https://research.google/blog/rss/", "weight": 1.4, "tags": ["ai", "research"]},
    {"name": "OpenAI", "url": "https://openai.com/news/rss.xml", "weight": 1.3, "tags": ["ai"]},
    {"name": "Hugging Face", "url": "https://huggingface.co/blog/feed.xml", "weight": 1.3, "tags": ["ai", "research"]},
    {"name": "NVIDIA Developer", "url": "https://developer.nvidia.com/blog/feed", "weight": 1.2, "tags": ["ai", "hw"]},
    {"name": "NVIDIA Blog", "url": "https://blogs.nvidia.com/feed/", "weight": 1.0, "tags": ["ai", "hw"]},
    # --- Görüntü işleme ---
    {"name": "LearnOpenCV", "url": "https://learnopencv.com/feed/", "weight": 1.4, "tags": ["cv"]},
    {"name": "PyImageSearch", "url": "https://pyimagesearch.com/feed/", "weight": 1.2, "tags": ["cv"]},
    # --- Çip & donanım ---
    {"name": "IEEE Spectrum Semis", "url": "https://spectrum.ieee.org/feeds/topic/semiconductors.rss", "weight": 1.3, "tags": ["chip"]},
    {"name": "Chips and Cheese", "url": "https://chipsandcheese.com/feed/", "weight": 1.4, "tags": ["hw", "chip"]},
    {"name": "SemiAnalysis", "url": "https://semianalysis.com/feed/", "weight": 1.4, "tags": ["chip", "hw"]},
    {"name": "ServeTheHome", "url": "https://www.servethehome.com/feed/", "weight": 1.0, "tags": ["hw"], "filter": True},
    {"name": "Tom's Hardware", "url": "https://www.tomshardware.com/feeds/all", "weight": 0.9, "tags": ["hw"], "filter": True},
    {"name": "Ars Technica", "url": "https://feeds.arstechnica.com/arstechnica/technology-lab", "weight": 0.9, "tags": ["hw"], "filter": True},
    # --- Topluluk ---
    {"name": "Hacker News", "url": "https://hnrss.org/frontpage?points=120", "weight": 1.0, "tags": [], "filter": True},
]

I = re.IGNORECASE

TAG_RULES = {
    "cv": re.compile(
        r"\b(computer vision|vision|image|images|imaging|video|segment\w*|object detection|detector|"
        r"diffusion|gaussian splatting|3dgs|nerf|depth estimation|pose estimation|ocr|camera|pixel\w*|"
        r"visual|multimodal|vlm|vlms|text-to-image|text-to-video|image generation|video generation|"
        r"stable diffusion|yolo\w*|opencv|lidar|point cloud|3d reconstruction|super-resolution|dino\w*|"
        r"world model\w*|sora|veo|midjourney|flux)\b", I),
    "ai": re.compile(
        r"\b(ai|a\.i\.|artificial intelligence|machine learning|deep learning|neural|llm|llms|"
        r"language models?|gpt[-\w.]*|claude|gemini|llama|transformers?|openai|anthropic|deepmind|"
        r"mistral|qwen|deepseek|chatbots?|ai agents?|agentic|inference|fine-tun\w*|hugging ?face|"
        r"reasoning model\w*|foundation model\w*)\b", I),
    "chip": re.compile(
        r"\b(chip|chips|chipmakers?|semiconductor\w*|tsmc|foundry|foundries|wafer\w*|lithography|"
        r"asml|euv|high-na|\d+ ?nm|angstrom|transistor\w*|fabs?|risc-v|arm holdings|socs?|npus?|"
        r"tpus?|asics?|hbm\d?e?|chiplets?|packaging|cowos)\b", I),
    "hw": re.compile(
        r"\b(gpus?|cpus?|nvidia|amd|intel|qualcomm|apple silicon|blackwell|rubin|hopper|h100|h200|"
        r"b200|b300|gb200|gb300|mi\d{3}x?|radeon|geforce|rtx ?\d*|ryzen|xeon|epyc|data ?cent(er|re)s?|"
        r"servers?|ddr\d|dram|nand|ssds?|pcie|cuda|rocm|supercomputer\w*|accelerators?|nvlink)\b", I),
    "robot": re.compile(
        r"\b(robot\w*|humanoids?|autonomous (driving|vehicles?)|self-driving|waymo|drones?|embodied)\b", I),
    "research": re.compile(
        r"\b(paper|arxiv|researchers?|study|benchmarks?|state-of-the-art|sota|open-source|"
        r"open source|open-weights?|dataset\w*)\b", I),
    "industry": re.compile(
        r"\b(funding|raises|raised|valuation|acquisition|acquires|ipo|startup|billion|lawsuit|"
        r"regulation|antitrust|export controls?|tariffs?|layoffs?)\b", I),
}

# İndirim / kampanya / alışveriş haberleri hiç alınmaz
EXCLUDE = re.compile(
    r"(\bsave \$|\bdeals?\b|\bdiscount\w*|% off\b|\bprice drop|\blowest price|\bcoupon|black friday|"
    r"cyber monday|prime day|\bon sale\b|\bbuying guide|\bbest .{0,30} to buy\b|\bgift guide)", I)

# Bir habere "konu" sayılması için en az biri eşleşmeli (filter=True kaynaklarda)
TOPIC_TAGS = {"cv", "ai", "chip", "hw", "robot"}

# Makalelerde geçen metotları uygulamadaki Metotlar bölümüne bağlamak için.
# Anahtarlar, Faz 4'teki metot sayfalarının id'leridir.
METHOD_RULES = {
    "convolution": re.compile(r"\b(?i:convolution(al)?)\b|\bCNNs?\b"),
    "attention": re.compile(r"\b(?i:(self-|cross-)?attention)\b"),
    "vit": re.compile(r"\b(?i:vision transformers?)\b|\bViTs?\b"),
    "resnet": re.compile(r"\bResNe[tX]\w*\b|\b(?i:residual connections?)\b"),
    "unet": re.compile(r"\bU-?Net\w*\b"),
    "fpn": re.compile(r"\b(?i:feature pyramid)\b|\bFPN\b"),
    "yolo": re.compile(r"\bYOLO\w*\b"),
    "detr": re.compile(r"\bDETR\b|\bRT-DETR\b"),
    "nms": re.compile(r"\b(?i:non-maximum suppression)\b|\bNMS\b"),
    "iou": re.compile(r"\bIoU\b|\b(?i:intersection over union)\b"),
    "sam": re.compile(r"\b(?i:segment anything)\b|\bSAM ?\d?\b"),
    "diffusion": re.compile(r"\b(?i:diffusion)\b"),
    "flow-matching": re.compile(r"\b(?i:flow matching|rectified flow)\b"),
    "vae": re.compile(r"\b(?i:variational auto-?encoders?)\b|\bVAEs?\b"),
    "gan": re.compile(r"\bGANs?\b|\b(?i:generative adversarial)\b"),
    "nerf": re.compile(r"\bNeRFs?\b|\b(?i:neural radiance)\b"),
    "gaussian-splatting": re.compile(r"\b(?i:gaussian splatting)\b|\b3DGS\b"),
    "clip": re.compile(r"\bCLIP\b|\b(?i:contrastive language)\b"),
    "contrastive": re.compile(r"\b(?i:contrastive learning|self-supervised)\b"),
    "distillation": re.compile(r"\b(?i:distillation|distill\w*)\b"),
    "quantization": re.compile(r"\b(?i:quantiz\w*)\b"),
    "lora": re.compile(r"\bLoRA\b|\b(?i:low-rank adaptation)\b"),
    "moe": re.compile(r"\b(?i:mixture[- ]of[- ]experts)\b|\bMoE\b"),
    "dino": re.compile(r"\bDINO\w*\b"),
    "mamba": re.compile(r"\bMamba\w*\b|\b(?i:state[- ]space models?)\b"),
    "deformable": re.compile(r"\b(?i:deformable)\b"),
    "anchors": re.compile(r"\b(?i:anchor[- ]?(boxes|box|free|based))\b"),
    "normalization": re.compile(r"\b(?i:batch ?norm\w*|layer ?norm\w*|group ?norm\w*|rms ?norm)\b"),
    "receptive-field": re.compile(r"\b(?i:receptive field)\b"),
    "pooling": re.compile(r"\b(?i:max[- ]pooling|average[- ]pooling)\b"),
    "rl": re.compile(r"\b(?i:reinforcement learning)\b|\bRLHF\b|\bGRPO\b|\bPPO\b"),
}
