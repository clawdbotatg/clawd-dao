//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;
import "./DeployHelpers.s.sol";
import { DeployCLAWDDAO } from "./DeployCLAWDDAO.s.sol";
contract DeployScript is ScaffoldETHDeploy {
  function run() external { DeployCLAWDDAO d = new DeployCLAWDDAO(); d.run(); }
}
