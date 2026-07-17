# Manuscript Review

## 1. Overview of the paper

The manuscript proposes a **forecast-conditioned dynamic-pricing framework for coordinating EV charging across coupled residential and commercial distribution feeders**. The framework combines three principal components:

1. A PatchTST model for forecasting conventional feeder demand.
2. A Histogram Gradient Boosting model for forecasting area-level EV charging demand.
3. A DDPG-based controller that generates feeder-specific dynamic-price adjustments.

The controller uses forecasted load, current feeder utilization, the baseline tariff, and previous pricing actions as its state. The intended objectives are peak shaving, valley filling, and redistribution of EV charging between the residential and commercial feeders. Local pricing targets, (\delta_{\mathrm{loc}}), are derived from feeder demand, while balancing targets, (\delta_{\mathrm{bal}}), are derived from differences in normalized feeder utilization.

The evaluation combines the Tetouan, Morocco electricity-consumption dataset with mobility profiles derived from the U.S. National Household Travel Survey. EV charging demand is synthetically generated using time-dependent charging intensity, local tariff sensitivity, and cross-feeder price differences. The authors compare conventional time-of-use pricing, peak–valley pricing, and the proposed peak–valley–balance pricing. Reported results include load-swing reductions of up to 69.0% for the residential feeder and 65.5% for the commercial feeder, together with narrower feeder-load distributions at higher EV penetration levels. 

The topic is timely, and integrating forecasting, dynamic pricing, and spatial charging flexibility is potentially valuable. The architecture is presented clearly, and the paper includes comparisons among forecasting models and reinforcement-learning algorithms. However, the present formulation contains several fundamental methodological issues. In particular, the RL controller largely learns to reproduce manually specified pricing targets, while the claimed model-free price response is generated through a predetermined synthetic elasticity model. The physical feeder representation and experimental validation are also insufficient for the paper’s network-level claims.

**Recommended decision: Major revision.**

---

# 2. Major comments

## Major Comment 1: The RL reward is circular and does not directly optimize the claimed operating objectives

The most important concern is the reward formulation in (8)–(11). The reward penalizes the difference between the DDPG action (\delta_k^{(z)}) and two analytically constructed targets:

[
\delta_{k,\mathrm{loc}}^{(z)}=\alpha d_k^{(z)}
]

and

[
\delta_{k,\mathrm{bal}}^{(z)}
=\beta\left(\nu_k^{(z)}-\nu_k^{(\bar z)}\right)
]

when the relevant feeder is more heavily utilized.

Thus, the controller is rewarded for reproducing predetermined pricing rules rather than for directly reducing the realized peak, variance, overload, energy cost, or inter-feeder utilization difference. If these target actions are already known from the current demand and utilization, they can be applied directly without DDPG. The current setup therefore resembles nonlinear function approximation or imitation of a hand-crafted controller, rather than reinforcement learning that discovers an optimal pricing policy.

There is also no clear mathematical reason why simultaneously minimizing the distance to two potentially different targets should produce the desired peak–valley–balance solution. With the absolute-error reward in (8), the policy is effectively selecting a compromise between (\delta_{\mathrm{loc}}) and (\delta_{\mathrm{bal}}). This does not necessarily minimize feeder variability or imbalance.

The authors should:

* Reformulate the reward using **post-action physical outcomes**, such as feeder-load variance, peak demand, utilization difference, constraint violations, charging cost, and unmet EV energy.
* Explain why RL is needed instead of directly evaluating (9)–(11).
* Include the direct analytical target controller as a baseline.
* Conduct an ablation comparing outcome-based and target-tracking rewards.
* Clearly define how local and balancing components are combined to obtain the final tariff.

Without this revision, the reported advantage cannot confidently be attributed to DDPG. 

---

## Major Comment 2: The “model-free” claim conflicts with the synthetic price-response model

The abstract and introduction emphasize that the framework does not require a prespecified price–demand elasticity model. However, EV demand is synthetically generated in (19) using explicit local tariff and cross-zone tariff effects, controlled by parameters such as (\eta_1^{(z)}) and (\eta_2^{(z)}). The environment therefore does contain an explicit, predetermined price-response model.

This creates a circular validation structure:

1. A chosen behavioral equation generates price-responsive EV demand.
2. HistGradientBoosting learns forecasts of that synthetically generated demand.
3. DDPG is trained in an environment governed by the same assumed behavior.
4. The resulting controller is then reported to induce price-responsive charging.

Consequently, the experiment primarily demonstrates that the controller works under the authors’ own assumed response function. It does not establish that the approach can learn unknown or heterogeneous real-world demand response. The very high EV-demand forecasting result, (R^2=0.994), may also be partly explained by the regularity of the synthetic generator rather than by predictive performance on empirical EV charging data.

The paper should provide:

* All values and distributions for (\eta_1), (\eta_2), (m^{(z)}), (\pi_k^{(z)}), noise terms, and price normalization.
* Evidence that these values correspond to empirically plausible charging elasticities.
* Sensitivity analyses across weak, moderate, strong, delayed, and asymmetric price responses.
* Tests under populations with nonresponsive and partially responsive users.
* Experiments in which the deployed response differs from the response assumed during training.
* Validation against real charging-session, tariff-response, or charging-station demand data where possible.

The claim should otherwise be revised from “without a pre-specified elasticity model” to a more limited statement, such as learning a pricing policy within a simulated price-responsive environment.

---

## Major Comment 3: The paper does not actually model distribution-feeder operation

Although the paper is framed around “coupled distribution feeders,” the experimental system appears to consist only of two aggregate demand time series. There is no feeder topology, bus-level load allocation, transformer model, line impedance, power-flow equation, voltage constraint, line-current limit, or feeder thermal rating.

The normalized utilization variables in (7) use (\bar d^{(r)}) and (\bar d^{(c)}), described as capacity or reference constraints, but their numerical values and physical meanings are not reported. The evaluation focuses on peak–valley range, load factor, and load standard deviation. These quantities measure profile smoothness but do not establish that the strategy alleviates voltage violations, line congestion, transformer overload, or losses.

A smoother aggregate demand profile can still be electrically infeasible because of localized loading or reactive-power and voltage conditions. Therefore, conclusions about mitigating feeder stress and congestion are currently stronger than the evidence supports.

The authors should either:

* Integrate the framework with a recognized feeder model, such as an IEEE radial distribution test feeder, and perform time-series power-flow analysis; or
* Reframe the paper as aggregate demand coordination rather than distribution-feeder operation.

At minimum, the evaluation should report:

* Maximum feeder utilization.
* Number and duration of capacity violations.
* Minimum and maximum bus voltage.
* Line and transformer loading.
* Active-power losses.
* Performance under contingencies and forecast errors.

A power-flow-constrained environment would considerably strengthen the technical contribution.

---

## Major Comment 4: EV charging feasibility, energy conservation, and customer impacts are not enforced

The framework treats EV demand as an aggregate quantity that can apparently be reduced or transferred according to price. However, the model does not enforce the basic service requirements of EV charging:

* Arrival and departure times.
* Initial and required state of charge.
* Battery capacity.
* Charger-power limits.
* Daily energy requirements.
* Maximum acceptable delay.
* Trip feasibility.
* Availability of chargers in the alternative feeder.
* User willingness to travel between charging locations.

It is therefore unclear whether peak shaving is achieved through legitimate temporal shifting or simply by suppressing charging demand. Similarly, the claimed spatial redistribution may assign charging to another area without verifying that the corresponding vehicles can physically reach or use those chargers.

This issue is especially important because Figure 10 reports that the mean feeder loads differ across ToU, PV, and PVB strategies. If the same EV population and energy requirement are used, total daily EV energy should ordinarily be conserved, apart from explicitly modeled efficiency losses or unmet charging. A difference in average load suggests that the strategies may be serving different quantities of charging energy.

The authors should add constraints or penalties for:

* Total required charging energy.
* Unserved energy.
* Charging completion probability.
* State-of-charge satisfaction at departure.
* Charger occupancy and capacity.
* Travel or relocation cost.
* Customer electricity expenditure.
* Distributional fairness among users.
* Utility revenue neutrality or revenue adequacy.

Results should separately report load-shaping performance and service-quality performance. A strategy that reduces peaks but leaves vehicles undercharged would not be operationally acceptable.

---

## Major Comment 5: The evaluation protocol is too limited to establish robustness or generalization

Several results appear to be based on a single “held-out showcase day.” It is not clear whether Figures 7–10 represent one day, a full test period, or multiple repeated simulations. If the kernel-density estimates are constructed from only 24 hourly observations, they are not statistically reliable.

The RL controller is trained for 10,000 episodes corresponding to approximately (2.4\times10^5) hourly interactions. This suggests that a 24-hour trajectory may have been replayed many times. If so, the policy could memorize a small collection of deterministic daily patterns instead of learning a generalizable control strategy.

The evaluation should be expanded to include:

* Results over the complete chronological test period.
* Separate seasonal, weekday, weekend, and extreme-load analyses.
* Multiple independent training seeds.
* Mean, standard deviation, and confidence intervals for RL results.
* Statistical tests for the performance differences.
* Out-of-distribution demand and mobility conditions.
* Perturbations to price elasticity and mobility behavior.
* Forecast-error sensitivity, including biased forecasts and extreme forecast misses.
* Training on one period and evaluation on a genuinely unseen period.
* Computational time for training and real-time inference.

The baseline set should also be strengthened. In addition to ToU, PPO, and SAC, the paper should compare against:

* Direct implementation of (9)–(11).
* Rule-based valley filling.
* Model predictive control.
* Optimization-based dynamic pricing.
* Independent feeder controllers without collaboration.
* DDPG without forecasts.
* DDPG with perfect forecasts.
* DDPG without (\delta_{\mathrm{bal}}).
* A single aggregate-feeder controller.

Reward convergence alone is insufficient to conclude that DDPG is superior because reward scales, implementation choices, and hyperparameter tuning may favor one method.

---

## Major Comment 6: The formulation and experimental description contain important internal inconsistencies

Several inconsistencies currently make the method difficult to interpret and reproduce.

### Controller architecture

The implementation section states that there is one actor–critic pair per distribution area with a shared replay buffer. However, Algorithm 1 and (26) describe a single actor producing the joint action

[
a_k=[\delta_k^{(r)},\delta_k^{(c)}].
]

These correspond to different centralized and multi-agent architectures. The manuscript should explicitly state whether the method is:

* One centralized actor and critic.
* Two independent agents.
* Two actors with a centralized critic.
* Two actor–critic pairs sharing experience.

### Meaning of (\delta_{\mathrm{loc}}) and (\delta_{\mathrm{bal}})

At different points, these quantities appear to be:

* Pricing targets.
* DDPG outputs.
* Separate pricing actions.
* Components of a final action.

However, the action equation contains only one adjustment per feeder. The paper needs an explicit final pricing map, for example,

[
\delta_k^{(z)}
=w_{\mathrm{loc}}\delta_{k,\mathrm{loc}}^{(z)}
+w_{\mathrm{bal}}\delta_{k,\mathrm{bal}}^{(z)},
]

or a clear explanation of how the actor produces and combines these signals.

### Forecast horizon

The state in (25) contains an (H)-step forecast trajectory, while the experimental section repeatedly describes one-step-ahead forecasting. The extension statement additionally refers to day-ahead forecasting. The actual forecast horizon used by the controller must be specified.

### Missing values

Important reproducibility parameters are absent, including:

* (\alpha), (\beta), (\lambda_{\mathrm{loc}}), and (\lambda_{\mathrm{bal}}) for all experiments.
* Feeder reference capacities.
* Action limits.
* Price units and normalization.
* Exploration-noise schedule.
* Replay-buffer size.
* Training episode construction.
* Environment reset procedure.
* Random seeds.

### Data aggregation and units

The manuscript states that 10-minute active-power measurements are aggregated to hourly resolution by **summing power**. Power should normally be averaged over the interval; summation produces an energy-related quantity and requires appropriate conversion. The manuscript then labels the result in MW. This preprocessing step may introduce a factor-of-six scaling error or, at minimum, dimensional ambiguity.

The reported EV demands of roughly 100–200 MW per feeder also appear very large relative to the original plotted baseline demand. The authors should provide a complete scaling derivation from number of vehicles, charger ratings, penetration percentage, and diversity factor to aggregate EV demand.

These issues must be resolved before the numerical findings can be independently interpreted.

---

# 3. Minor comments

1. **Three stages versus four stages:** Section III describes a three-stage pipeline, whereas the caption of Figure 1 describes four stages. Use one consistent decomposition.

2. **Figure 4 caption:** The caption refers to “EV charging demand prediction,” while the surrounding subsection describes conventional distribution-network load forecasting. This should be corrected.

3. **Figure 2 labeling:** The figure and its surrounding text should clearly distinguish conventional load, total feeder load, and EV load. The current “Hourly EV Load Demand” wording appears inconsistent with the dataset description.

4. **Discount-factor indexing:** The objective initially uses (\gamma^k), while (29) uses (\gamma^{k-1}). Adopt a consistent convention.

5. **Dimensional consistency in (9):** Multiplying demand in MW directly by (\alpha) to obtain a tariff adjustment requires units for (\alpha). State the units or normalize demand before applying the equation.

6. **Baseline tariff notation:** The manuscript alternates between (p_k^{\mathrm{base}}) and (p_k^{\mathrm{base},(z)}). Clarify whether the baseline tariff is common to both feeders or feeder-specific.

7. **Definition of EV penetration:** Explain whether 10%, 20%, and 30% refer to vehicle ownership, maximum load, energy consumption, charger count, or percentage of feeder demand.

8. **Mapping of substations:** The Tetouan dataset contains three consumption zones, but the study uses residential and commercial feeders. Explain which original zones were selected, combined, or relabeled, and justify their classifications.

9. **Chronological splitting:** State the exact dates used for training, validation, and testing. An 80/20 split alone is insufficient, particularly when hyperparameters were selected.

10. **Forecast metrics:** Add MAE, normalized RMSE, MAPE or a robust alternative, and feeder-specific results instead of reporting only averages across feeders.

11. **KDE presentation:** State the number of observations used in Figures 9 and 10, the kernel and bandwidth, and whether the samples come from one day or the entire test period.

12. **Figure readability:** Several legends, axis labels, and annotations in Figures 1 and 6–10 are too small for a two-column journal format. Increase font sizes and simplify dual-axis plots.

13. **Use tables for principal outcomes:** Peak reduction, load factor, standard deviation, charging cost, and imbalance metrics should be consolidated into tables rather than appearing only in prose.

14. **Training-loss interpretation:** Actor loss does not have a universal monotonic interpretation, and raw actor/critic losses cannot be directly compared across SAC and DDPG without careful normalization. The discussion around Figure 6 should be moderated.

15. **Price bounds:** The text states that actions are bounded, but the actual lower and upper tariff limits are absent. State whether negative adjustments or prices are allowed.

16. **Tariff realism:** Explain whether tariff values such as 0.4, 0.7, and 1.0 are normalized or represent a currency/kWh value. Include conversion to realistic retail prices.

17. **Typographical correction:** Insert a space in “respectively.The parameters” following (11).

18. **Table II punctuation:** Correct “Best values per column in bold.).”

19. **Terminology:** Use either “zone,” “network,” “distribution area,” or “feeder” consistently. These terms currently appear interchangeable despite having different electrical meanings.

20. **Prior conference publication:** The introduction should explicitly identify the earlier conference paper and clearly summarize the new journal contributions. This distinction should not be confined to the separate extension statement on pages 14–15.

21. **Reproducibility:** Provide source code, processed datasets, synthetic-demand generation scripts, trained-model seeds, and complete environment configuration.

22. **Conclusion:** The conclusion should acknowledge that the EV load and price response are synthetic, that no power-flow model is currently included, and that validation is limited to one aggregate dataset.

Overall, the manuscript presents an interesting integrated concept, but the reward design, synthetic response environment, missing physical-network constraints, and lack of charging-service feasibility need substantial revision before the reported benefits can be considered convincing.
