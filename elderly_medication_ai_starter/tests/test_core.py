from medai.catalog import match_name, identify, side_effect_lookup, ddi_lookup

def test_alias():
    matches = match_name('PARACETAMOL')
    assert any(x['drug_name'].casefold()=='acetaminophen' for x in matches)

def test_no_unverified_brand_auto_resolution():
    r = identify([{'text':'Panadol Extra','confidence':0.99}])
    assert r['status']=='ambiguous', r

def test_generic_candidate():
    r = identify([{'text':'PARACETAMOL','confidence':0.99},{'text':'500 mg','confidence':0.99}])
    assert r['status']=='needs_confirmation'
    assert r['recognition_type']=='generic_candidate'

def test_side_effect_data():
    a = match_name('acetaminophen')[0]
    r = side_effect_lookup(a['drug_id'])
    assert r['drug_name'].casefold()=='acetaminophen'
    assert r['total_listed_terms'] > 0

def test_unknown_ddi_is_not_safe():
    a = match_name('acetaminophen')[0]['drug_id']
    b = match_name('carnitine')[0]['drug_id']
    r = ddi_lookup([a,b])
    assert r['status']=='insufficient_data'
    assert len(r['unassessed_pairs']) == 1

def test_explanation_does_not_claim_safety():
    from medai.api import explain, ExplanationRequest
    a = match_name('acetaminophen')[0]['drug_id']
    b = match_name('carnitine')[0]['drug_id']
    result = explain(ExplanationRequest(drug_id=a, other_drug_ids=[b]))
    assert 'bukan berarti kombinasi tersebut aman' in result['text']
