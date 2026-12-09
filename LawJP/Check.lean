import LawJP.ReadingFaults
import LawJP.Logic
import LawJP.Historical
import LawJP.TaxCivil

/-! Print the axiom dependencies of the headline theorems, so a reader can see
that each result is closed by evaluation and not by `sorry`. -/

#print axioms LawJP.ReadingFaults.immigration_13_read_across_fails
#print axioms LawJP.ReadingFaults.railway_46_reference_cannot_resolve
#print axioms LawJP.ReadingFaults.care_rule_181_read_across_fails
#print axioms LawJP.ReadingFaults.care_order_57_read_across_fails
#print axioms LawJP.ReadingFaults.drug_qms_21_read_across_fails
#print axioms LawJP.ReadingFaults.device_qms_83_read_across_fails
#print axioms LawJP.ReadingFaults.eia_19_3_read_across_fails
#print axioms LawJP.ReadingFaults.gas_10_read_across_fails
#print axioms LawJP.Logic.land_lease_3_and_civil_604_disagree
#print axioms LawJP.Logic.labor_60_tension_at_17
#print axioms LawJP.Logic.proposal_deadline_precedes_earliest_notice
#print axioms LawJP.Logic.criminal_procedure_lacks_98_17
#print axioms LawJP.Historical.election_2019_display_duty_is_unpenalised
#print axioms LawJP.Historical.election_2019_only_display_duty_is_unpenalised
#print axioms LawJP.TaxCivil.local_tax_603_2_2_read_across_fails
#print axioms LawJP.TaxCivil.tsm_87_5_read_across_fails
#print axioms LawJP.TaxCivil.tsm_88_3_read_across_fails
#print axioms LawJP.TaxCivil.tsm_transitional_read_across_drops_42_5
#print axioms LawJP.TaxCivil.share_asymmetry
