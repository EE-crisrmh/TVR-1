%%TODO For the LQR
%{
LQR is mostly proven stable in adverse conditions including the snappy
gimbal variant

1. Consolidate simulation files so that multiple sims can share parameters
2. set up a full HiL workflow to ensure that state estimation can be fed
and we can properly test the code against real data 
2a. Begin integration of the LQR and Kalman Estimator

(optional) more adverse conditions can be run with more extreme dryden
turbulence simulations to uncover edge cases and faults, however the system
has been proven stable in multiple adverse conditions with significant
margin and stability.

For further optimization due to the slew rate being significantly
underused an even snappier gimbal configuration can be considered.


%}