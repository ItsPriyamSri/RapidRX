"""Builds assets/medicines/medicines.json from the table below.

Curated by hand: generic salts from India's National List of Essential
Medicines (outpatient-relevant), plus common Indian brands for them. Brands
carry no strength; the strength comes from what was said or printed.
A match only *proposes* a name: a person confirms it on the verify step.
Run: python3 tools/build_medicine_db.py
"""
import json, pathlib

# brand | salt + salt | form
BRANDS = """
Telma|Telmisartan|tablet
Telma H|Telmisartan + Hydrochlorothiazide|tablet
Telma AM|Telmisartan + Amlodipine|tablet
Telmikind|Telmisartan|tablet
Amlong|Amlodipine|tablet
Amlokind|Amlodipine|tablet
Amlodac|Amlodipine|tablet
Stamlo|Amlodipine|tablet
Amlopres AT|Amlodipine + Atenolol|tablet
Losar|Losartan|tablet
Repace|Losartan|tablet
Olmezest|Olmesartan|tablet
Olsar|Olmesartan|tablet
Cilacar|Cilnidipine|tablet
Nicardia|Nifedipine|tablet
Cardace|Ramipril|tablet
Envas|Enalapril|tablet
Aten|Atenolol|tablet
Tenormin|Atenolol|tablet
Metolar|Metoprolol|tablet
Met XL|Metoprolol|tablet
Concor|Bisoprolol|tablet
Nebicard|Nebivolol|tablet
Arkamine|Clonidine|tablet
Lasix|Furosemide|tablet
Dytor|Torsemide|tablet
Aldactone|Spironolactone|tablet
Sorbitrate|Isosorbide Dinitrate|tablet
Monotrate|Isosorbide Mononitrate|tablet
Nikoran|Nicorandil|tablet
Lanoxin|Digoxin|tablet
Warf|Warfarin|tablet
Acitrom|Acenocoumarol|tablet
Ecosprin|Aspirin|tablet
Ecosprin AV|Aspirin + Atorvastatin|capsule
Clopilet|Clopidogrel|tablet
Clavix|Clopidogrel|tablet
Deplatt A|Clopidogrel + Aspirin|tablet
Atorva|Atorvastatin|tablet
Storvas|Atorvastatin|tablet
Lipitor|Atorvastatin|tablet
Rosuvas|Rosuvastatin|tablet
Rozavel|Rosuvastatin|tablet
Glycomet|Metformin|tablet
Glycomet GP|Metformin + Glimepiride|tablet
Gluconorm|Metformin|tablet
Obimet|Metformin|tablet
Amaryl|Glimepiride|tablet
Glimy|Glimepiride|tablet
Glynase|Glipizide|tablet
Daonil|Glibenclamide|tablet
Diamicron|Gliclazide|tablet
Pioz|Pioglitazone|tablet
Januvia|Sitagliptin|tablet
Istavel|Sitagliptin|tablet
Janumet|Sitagliptin + Metformin|tablet
Galvus|Vildagliptin|tablet
Galvus Met|Vildagliptin + Metformin|tablet
Trajenta|Linagliptin|tablet
Jardiance|Empagliflozin|tablet
Forxiga|Dapagliflozin|tablet
Lantus|Insulin Glargine|injection
Basalog|Insulin Glargine|injection
Huminsulin|Human Insulin|injection
Mixtard|Human Insulin|injection
Novorapid|Insulin Aspart|injection
Thyronorm|Levothyroxine|tablet
Eltroxin|Levothyroxine|tablet
Thyrox|Levothyroxine|tablet
Neo Mercazole|Carbimazole|tablet
Pan|Pantoprazole|tablet
Pan D|Pantoprazole + Domperidone|capsule
Pantocid|Pantoprazole|tablet
Pantocid DSR|Pantoprazole + Domperidone|capsule
Pantop|Pantoprazole|tablet
Omez|Omeprazole|capsule
Ocid|Omeprazole|capsule
Razo|Rabeprazole|tablet
Razo D|Rabeprazole + Domperidone|capsule
Rabeloc|Rabeprazole|tablet
Nexpro|Esomeprazole|tablet
Aciloc|Ranitidine|tablet
Rantac|Ranitidine|tablet
Famocid|Famotidine|tablet
Gelusil|Aluminium Hydroxide + Magnesium Hydroxide|syrup
Digene|Aluminium Hydroxide + Magnesium Hydroxide|syrup
Sucral|Sucralfate|syrup
Ondem|Ondansetron|tablet
Emeset|Ondansetron|tablet
Domstal|Domperidone|tablet
Perinorm|Metoclopramide|tablet
Cyclopam|Dicyclomine + Paracetamol|tablet
Meftal Spas|Mefenamic Acid + Dicyclomine|tablet
Buscopan|Hyoscine Butylbromide|tablet
Lopamide|Loperamide|capsule
Imodium|Loperamide|capsule
Electral|Oral Rehydration Salts|powder
Duphalac|Lactulose|syrup
Cremaffin|Liquid Paraffin + Milk of Magnesia|syrup
Dulcolax|Bisacodyl|tablet
Udiliv|Ursodeoxycholic Acid|tablet
Sporlac|Lactobacillus|tablet
Econorm|Saccharomyces Boulardii|sachet
Dolo|Paracetamol|tablet
Crocin|Paracetamol|tablet
Calpol|Paracetamol|tablet
Pacimol|Paracetamol|tablet
Combiflam|Ibuprofen + Paracetamol|tablet
Brufen|Ibuprofen|tablet
Voveran|Diclofenac|tablet
Zerodol|Aceclofenac|tablet
Zerodol P|Aceclofenac + Paracetamol|tablet
Hifenac|Aceclofenac|tablet
Nucoxia|Etoricoxib|tablet
Meftal|Mefenamic Acid|tablet
Ultracet|Tramadol + Paracetamol|tablet
Tramazac|Tramadol|capsule
Augmentin|Amoxicillin + Clavulanic Acid|tablet
Moxikind CV|Amoxicillin + Clavulanic Acid|tablet
Clavam|Amoxicillin + Clavulanic Acid|tablet
Mox|Amoxicillin|capsule
Novamox|Amoxicillin|capsule
Azithral|Azithromycin|tablet
Azee|Azithromycin|tablet
Ciplox|Ciprofloxacin|tablet
Cifran|Ciprofloxacin|tablet
Oflox|Ofloxacin|tablet
Zenflox|Ofloxacin|tablet
Levoflox|Levofloxacin|tablet
Norflox|Norfloxacin|tablet
Taxim O|Cefixime|tablet
Zifi|Cefixime|tablet
Cefakind|Cefuroxime|tablet
Ceftum|Cefuroxime|tablet
Cepodem|Cefpodoxime|tablet
Monocef|Ceftriaxone|injection
Metrogyl|Metronidazole|tablet
Flagyl|Metronidazole|tablet
Doxy 1|Doxycycline|capsule
Niftran|Nitrofurantoin|capsule
Septran|Cotrimoxazole|tablet
Bactrim|Cotrimoxazole|tablet
Forcan|Fluconazole|tablet
Zocon|Fluconazole|tablet
Candiforce|Itraconazole|capsule
Terbicip|Terbinafine|tablet
Zentel|Albendazole|tablet
Ivermectol|Ivermectin|tablet
Zovirax|Acyclovir|tablet
Valcivir|Valacyclovir|tablet
Fluvir|Oseltamivir|capsule
R Cin|Rifampicin|capsule
Akurit 4|Rifampicin + Isoniazid + Pyrazinamide + Ethambutol|tablet
Combutol|Ethambutol|tablet
Lariago|Chloroquine|tablet
HCQS|Hydroxychloroquine|tablet
Allegra|Fexofenadine|tablet
Cetzine|Cetirizine|tablet
Okacet|Cetirizine|tablet
Levocet|Levocetirizine|tablet
Montair LC|Montelukast + Levocetirizine|tablet
Montek LC|Montelukast + Levocetirizine|tablet
Avil|Pheniramine|tablet
Asthalin|Salbutamol|inhaler
Levolin|Levosalbutamol|inhaler
Deriphyllin|Etofylline + Theophylline|tablet
Budecort|Budesonide|inhaler
Foracort|Formoterol + Budesonide|inhaler
Seroflo|Salmeterol + Fluticasone|inhaler
Duolin|Levosalbutamol + Ipratropium|inhaler
Mucinac|Acetylcysteine|tablet
Ascoril|Terbutaline + Bromhexine + Guaifenesin|syrup
Benadryl|Diphenhydramine|syrup
Grilinctus|Dextromethorphan + Chlorpheniramine|syrup
Sinarest|Paracetamol + Phenylephrine + Chlorpheniramine|tablet
Wysolone|Prednisolone|tablet
Omnacortil|Prednisolone|tablet
Medrol|Methylprednisolone|tablet
Dexona|Dexamethasone|tablet
Decdan|Dexamethasone|tablet
Folitrax|Methotrexate|tablet
Saaz|Sulfasalazine|tablet
Zyloric|Allopurinol|tablet
Febuget|Febuxostat|tablet
Zycolchin|Colchicine|tablet
Gabapin|Gabapentin|tablet
Pregabid|Pregabalin|capsule
Lyrica|Pregabalin|capsule
Eptoin|Phenytoin|tablet
Tegretol|Carbamazepine|tablet
Valparin|Sodium Valproate|tablet
Encorate|Sodium Valproate|tablet
Levipil|Levetiracetam|tablet
Keppra|Levetiracetam|tablet
Frisium|Clobazam|tablet
Clonotril|Clonazepam|tablet
Rivotril|Clonazepam|tablet
Alprax|Alprazolam|tablet
Ativan|Lorazepam|tablet
Nexito|Escitalopram|tablet
Fludac|Fluoxetine|capsule
Daxid|Sertraline|tablet
Tryptomer|Amitriptyline|tablet
Mirtaz|Mirtazapine|tablet
Oleanz|Olanzapine|tablet
Sizodon|Risperidone|tablet
Qutipin|Quetiapine|tablet
Syndopa|Levodopa + Carbidopa|tablet
Pacitane|Trihexyphenidyl|tablet
Donep|Donepezil|tablet
Vertin|Betahistine|tablet
Stugeron|Cinnarizine|tablet
Sibelium|Flunarizine|tablet
Urimax|Tamsulosin|capsule
Veltam|Tamsulosin|capsule
Dutas|Dutasteride|capsule
Urispas|Flavoxate|tablet
Shelcal|Calcium Carbonate + Cholecalciferol|tablet
Calcimax|Calcium Carbonate + Cholecalciferol|tablet
Uprise D3|Cholecalciferol|capsule
Calcirol|Cholecalciferol|sachet
Becosules|Vitamin B Complex|capsule
Neurobion Forte|Vitamin B Complex|tablet
Livogen|Ferrous Fumarate + Folic Acid|tablet
Autrin|Ferrous Fumarate + Folic Acid|capsule
Dexorange|Ferric Ammonium Citrate|syrup
Folvite|Folic Acid|tablet
Limcee|Ascorbic Acid|tablet
"""

# Essential salts with no brand above, indexed as generics too.
EXTRA_GENERICS = """
Hydrochlorothiazide|tablet
Chlorthalidone|tablet
Propranolol|tablet
Carvedilol|tablet
Prazosin|tablet
Diltiazem|tablet
Verapamil|tablet
Amiodarone|tablet
Heparin|injection
Insulin|injection
Methyldopa|tablet
Labetalol|tablet
Potassium Chloride|syrup
Zinc|tablet
Erythromycin|tablet
Cephalexin|capsule
Clarithromycin|tablet
Linezolid|tablet
Isoniazid|tablet
Pyrazinamide|tablet
Artesunate|tablet
Primaquine|tablet
Tinidazole|tablet
Clotrimazole|cream
Permethrin|cream
Mebendazole|tablet
Morphine|tablet
Haloperidol|tablet
Lithium|tablet
Diazepam|tablet
Phenobarbitone|tablet
Ranolazine|tablet
Trimetazidine|tablet
Tamoxifen|tablet
Misoprostol|tablet
Mifepristone|tablet
Progesterone|tablet
Ethinylestradiol|tablet
Methylcobalamin|tablet
Vitamin A|capsule
Albumin|injection
"""

entries = []
salts = {}
for line in BRANDS.strip().splitlines():
    brand, salt, form = [x.strip() for x in line.split("|")]
    ss = [x.strip() for x in salt.split("+")]
    entries.append({"b": brand, "s": ss, "f": form})
    for x in ss:
        salts.setdefault(x, form)
for line in EXTRA_GENERICS.strip().splitlines():
    name, form = [x.strip() for x in line.split("|")]
    salts.setdefault(name, form)
for name, form in sorted(salts.items()):
    entries.append({"b": name, "s": [name], "f": form, "g": True})

out = pathlib.Path(__file__).resolve().parent.parent / "assets/medicines/medicines.json"
out.write_text(json.dumps({"v": 1, "entries": entries}, separators=(",", ":")))
print(len(entries), "entries,", sum(1 for e in entries if e.get("g")), "generics ->", out)
