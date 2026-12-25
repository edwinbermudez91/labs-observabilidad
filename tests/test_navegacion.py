"""Comprobaciones de los enlaces de retorno y anclas de las guías."""
import unittest
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))
import docs  # noqa: E402


class Navegacion(unittest.TestCase):
    def test_anclas_con_unicode_repetidas_y_explicitas(self):
        texto = ('<a id="catalogo"></a>\n## Catálogo\n## Catálogo\n'
                 '### GameDay integrado: pedido fallido\n```bash\n# falso\n```\n')
        anclas = docs.anclas_markdown(texto)
        self.assertTrue({"catalogo", "catálogo", "catálogo-1",
                         "gameday-integrado-pedido-fallido"} <= anclas)
        self.assertNotIn("catlogo", anclas)
        self.assertNotIn("falso", anclas)

    def test_enlaces_del_repositorio(self):
        self.assertEqual(docs.enlaces(), [])

    def test_retorno_al_catalogo_en_las_guias(self):
        guias = [*docs.LABS, docs.DOCS / "00-preparacion-entorno.md",
                 ROOT / "prometheus-linux/README.md",
                 docs.DOCS / "proyecto-integrador-a-plataforma-tls-gitops.md",
                 docs.DOCS / "proyecto-integrador-c-thanos-minio.md",
                 docs.DOCS / "compatibilidad-y-diagnostico.md"]
        for guia in guias:
            with self.subTest(guia=guia):
                self.assertIn("../README.md#catalogo", guia.read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
