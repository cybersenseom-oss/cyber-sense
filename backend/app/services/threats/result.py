from dataclasses import dataclass, field


@dataclass
class ProviderHit:
    name: str
    status: str
    detail: dict = field(default_factory=dict)

    def row(self) -> dict:
        flat = {"name": self.name, "status": self.status}
        for key, value in self.detail.items():
            if value is None or value == "":
                continue
            if isinstance(value, list):
                text = ", ".join(str(item) for item in value if item not in (None, ""))
            elif isinstance(value, dict):
                continue
            else:
                text = str(value)
            text = text.strip()
            if text:
                flat[key] = text[:240]
        return flat
