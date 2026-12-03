within NHES.Systems.EnergyStorage.PCM_HITB.PCM_Materials;
package PCM_HITB_2_Sin "PCM_HITB_using_sin_and_cos with literature values"
  //Cp(T)_melting = a*T^2+b*T+c*sin(k*T)+d*cos(k*T)+e
  //Under construction 7/25/2022
  extends TRANSFORM.Media.Interfaces.Solids.PartialSimpleAlloy(
    mediumName="GenericSolid",
    T_min=273.15,
    T_max=1100);
  constant Modelica.Units.SI.Temperature T_melt = 450+273.15;
  constant Modelica.Units.SI.Temperature T_meltmin = T_melt - 4.0;
  constant Modelica.Units.SI.Temperature T_meltplus = T_melt + 4.0;
 // constant Modelica.Units.SI.Temperature T_meltmin = T_melt - 1.5;
 // constant Modelica.Units.SI.Temperature T_meltplus = T_melt + 1.5;

  constant Real m1(unit = "J/(kg.K.K)") = 0.194;
                                                 //Linear slope for Cp function at T<T_melt (solid)
  constant Real b1(unit = "J/(kg.K)") = 652.128;
                                                 //Cp at T=0, y-intercept value for solid state
  constant Real m3(unit = "J/(kg.K.K)") = -0.194;
                                                  //Linear slope for Cp function at T>T_melt (liquid)
  constant Real b3(unit = "J/(kg.K)") = 1188.57;
                                                 //y-intercept during liquid state
  constant Real h_melt(unit = "J/kg") = 310000;
                                                //latent heat of fusion
  constant Real fT(unit = "1/K") = 2*Modelica.Constants.pi/(T_meltplus-T_meltmin);
                                                                                   //New constant

  redeclare function extends specificEnthalpy
    "Specific enthalpy"

  protected
      Real a(unit = "J/(kg.K.K.K)");
      Real b(unit = "J/(kg.K.K)");
      Real c(unit = "J/(kg.K)");
      Real d(unit = "J/(kg.K)");
      Real e(unit = "J/(kg.K)");

      parameter Real A_mat[5,5] = {{melt_band^2,-melt_band,sin(-fT*melt_band), cos(-fT*melt_band),1},
                              {melt_band^2, melt_band, sin(fT*melt_band), cos(fT*melt_band),1},
                              {-2*melt_band,1,fT*cos(-fT*melt_band),-fT*sin(-fT*melt_band),0},
                              {2*melt_band,1,fT*cos(fT*melt_band),-fT*sin(fT*melt_band),0},
                              {2*melt_band^3/3,0,-cos(fT*melt_band)/fT+cos(-fT*melt_band)/fT,sin(fT*melt_band)/fT-sin(-fT*melt_band)/fT,2*melt_band}};
      // cp in the band is a polynomial in x = T - T_melt: same curve as in absolute T, but the 5x5 system is
      // well conditioned (cond ~1e2-1e5 instead of ~1e12), so h and its derivative carry no round-off noise.
      parameter Real b_mat[5] = {m1*T_meltmin+b1,m3*T_meltplus+b3, m1, m3, m1*(T_melt*T_melt-T_meltmin*T_meltmin)/2+b1*(T_melt-T_meltmin)+m3*(T_meltplus*T_meltplus-T_melt*T_melt)/2+b3*(T_meltplus-T_melt)+h_melt};
      Real x_mat[5];

      Modelica.Units.SI.Temperature dTmelt = T_meltplus-T_meltmin;
      Modelica.Units.SI.Temperature Tuse;
  algorithm
      x_mat := Modelica.Math.Matrices.solve(A_mat,b_mat);
      a := x_mat[1];
      b := x_mat[2];
      c := x_mat[3];
      d := x_mat[4];
      e := x_mat[5];
      Tuse:=min(max(state.T,T_meltmin),T_meltplus);
      h := h_melt*(Tuse-T_meltmin)/dTmelt+m1/2*min(T_melt^2,state.T^2)+b1*min(T_melt,state.T)+m3/2*(max(T_melt^2,state.T^2)-T_melt^2)+b3*(max(T_melt,state.T)-T_melt);
      if state.T<T_meltmin then
        h := m1/2*state.T*state.T + b1*state.T;
      elseif state.T>T_meltplus then
        h := m3/2*(state.T*state.T-T_meltplus*T_meltplus)+b3*(state.T-T_meltplus) + a*2*melt_band^3/3+c/fT*(cos(-fT*melt_band)-cos(fT*melt_band))+d/fT*(sin(fT*melt_band)-sin(-fT*melt_band))+e*2*melt_band+m1/2*T_meltmin*T_meltmin+b1*T_meltmin;
      else
        h := a*((state.T-T_melt)^3+melt_band^3)/3+b*((state.T-T_melt)^2-melt_band^2)/2+c/fT*(cos(-fT*melt_band)-cos(fT*(state.T-T_melt)))+d/fT*(sin(fT*(state.T-T_melt))-sin(-fT*melt_band))+e*(state.T-T_meltmin)+m1/2*T_meltmin*T_meltmin+b1*T_meltmin;
     end if;
  end specificEnthalpy;

  redeclare function extends density
    "Density"
  protected
    Modelica.Units.SI.Density solid;
    Modelica.Units.SI.Density liquid;
  algorithm
    solid := 2380;
    liquid := 2380;
    d := 0.5*(Modelica.Math.tanh(2*Modelica.Constants.pi*(state.T-T_melt)/(T_meltplus-T_meltmin))+1)*liquid + 0.5*(Modelica.Math.tanh(-2*Modelica.Constants.pi*(state.T-T_melt)/(T_meltplus-T_meltmin))+1)*solid;
  end density;

  redeclare function extends thermalConductivity
    "Thermal conductivity"
  protected
    Modelica.Units.SI.ThermalConductivity solid;
    Modelica.Units.SI.ThermalConductivity liquid;
  algorithm
    //solid := -0.00536*state.T + 112; //20?
   // solid := -0.08823529*state.T + 142.925;
   // liquid := -0.04*state.T+78.926;
    //   solid := -0.08823529*state.T + 112.925;
  //  liquid := -0.04*state.T+53.926;
    //liquid :=-0.00536*state.T + 111.7;
    solid := 22.5;
    liquid := 0.7*22.5;

    lambda := 0.5*(Modelica.Math.tanh(2*Modelica.Constants.pi*(state.T-T_melt)/(T_meltplus-T_meltmin))+1)*liquid + 0.5*(Modelica.Math.tanh(-2*Modelica.Constants.pi*(state.T-T_melt)/(T_meltplus-T_meltmin))+1)*solid;
  end thermalConductivity;

  redeclare function extends specificHeatCapacityCp
    "Specific heat capacity"
  protected
      Real a(unit = "J/(kg.K.K.K)");
      Real b(unit = "J/(kg.K.K)");
      Real c(unit = "J/(kg.K)");
      Real d(unit = "J/(kg.K)");
      Real e(unit = "J/(kg.K)");
    parameter Real A_mat[5,5] = {{melt_band^2,-melt_band,sin(-fT*melt_band), cos(-fT*melt_band),1},
                              {melt_band^2, melt_band, sin(fT*melt_band), cos(fT*melt_band),1},
                              {-2*melt_band,1,fT*cos(-fT*melt_band),-fT*sin(-fT*melt_band),0},
                              {2*melt_band,1,fT*cos(fT*melt_band),-fT*sin(fT*melt_band),0},
                              {2*melt_band^3/3,0,-cos(fT*melt_band)/fT+cos(-fT*melt_band)/fT,sin(fT*melt_band)/fT-sin(-fT*melt_band)/fT,2*melt_band}};
      // cp in the band is a polynomial in x = T - T_melt: same curve as in absolute T, but the 5x5 system is
      // well conditioned (cond ~1e2-1e5 instead of ~1e12), so h and its derivative carry no round-off noise.
        parameter Real b_mat[5] = {m1*T_meltmin+b1,m3*T_meltplus+b3, m1, m3, m1*(T_melt*T_melt-T_meltmin*T_meltmin)/2+b1*(T_melt-T_meltmin)+m3*(T_meltplus*T_meltplus-T_melt*T_melt)/2+b3*(T_meltplus-T_melt)+h_melt};
      Real x_mat[5];

      Modelica.Units.SI.Temperature dTmelt = T_meltplus-T_meltmin;

  algorithm
      x_mat := Modelica.Math.Matrices.solve(A_mat,b_mat);
      a := x_mat[1];
      b := x_mat[2];
      c := x_mat[3];
      d := x_mat[4];
      e := x_mat[5];
      if state.T<T_meltmin then
        cp := m1*state.T+b1;
      elseif state.T>T_meltplus then
        cp := m3*state.T+b3;
      else
        cp := a*(state.T-T_melt)^2+b*(state.T-T_melt)+c*sin(fT*(state.T-T_melt))+d*cos(fT*(state.T-T_melt))+e;
      end if;
  end specificHeatCapacityCp;

    redeclare function extends linearExpansionCoefficient
    "Linear expansion coefficient"
  protected
              Real solid(unit = "1/K") = 0;
              Real liquid(unit = "1/K") = 2.2e-5;
    algorithm
    alpha := 0.5*(Modelica.Math.tanh(Modelica.Constants.pi*(state.T-T_meltmin)/(T_meltplus-T_melt))+1)*liquid;
    end linearExpansionCoefficient;
end PCM_HITB_2_Sin;
