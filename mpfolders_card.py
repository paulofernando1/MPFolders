"""
MPFolders Card — Edição Portable (Copia do Cartão & Comparar Pastas).
Projetado para execução direta de dentro de cartões SD / gravadores / câmeras,
com detecção automática da pasta de origem e operação zero-rastro.
"""

from gerenciador_projetos_backup import App, enable_windows_dpi_awareness


if __name__ == "__main__":
    enable_windows_dpi_awareness()
    app = App(portable_mode=True)
    app.mainloop()
