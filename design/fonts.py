from pathlib import Path
import urllib.request
sources = {
 'title': 'barlowcondensed/v13/HTxyL3I-JCGChYJ8VI-L6OO_au7B6xTrf3fWvA',
 'black': 'barlowcondensed/v13/HTxyL3I-JCGChYJ8VI-L6OO_au7B6xTrW3bWvA',
 **{k:'inter/v21/UcCO3FwrK3iLTeHuS_nVMrMxCp50SjIw2boKoduKmMEVu'+v+'MZg' for k,v in zip(
 ['regular','medium','semibold','bold','extrabold','heavy'],['Lyf','I6f','GKY','FuY','DyY','BWY'])}}
def fontfile(name):
    path = Path(__file__).parent / '.fonts' / (name + '.ttf')
    path.parent.mkdir(exist_ok=True)
    if not path.exists():
        urllib.request.urlretrieve('https://fonts.gstatic.com/s/'+sources[name]+'.ttf',path)
    return str(path)
