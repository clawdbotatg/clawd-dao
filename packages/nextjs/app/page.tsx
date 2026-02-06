"use client";

import { useState } from "react";
import { Address } from "@scaffold-ui/components";
import type { NextPage } from "next";
import { formatUnits, parseUnits } from "viem";
import { useAccount } from "wagmi";
import { useScaffoldReadContract, useScaffoldWriteContract, useScaffoldEventHistory } from "~~/hooks/scaffold-eth";

const DAO_ADDRESS = "0xD5D31d5b05e38a02a8abe95C11A71254C12e2eae";

const formatClawd = (v: bigint | undefined): string => {
  if (!v) return "0";
  const n = parseFloat(formatUnits(v, 18));
  if (n >= 1_000_000) return `${(n / 1_000_000).toFixed(2)}M`;
  if (n >= 1_000) return `${(n / 1_000).toFixed(1)}K`;
  return n.toFixed(0);
};

const Home: NextPage = () => {
  const { address } = useAccount();
  const { data: totalVotes } = useScaffoldReadContract({ contractName: "CLAWDDAO", functionName: "totalVotes" });
  const { data: totalBurned } = useScaffoldReadContract({ contractName: "CLAWDDAO", functionName: "totalBurned" });
  const { data: allowance } = useScaffoldReadContract({ contractName: "CLAWD", functionName: "allowance", args: [address, DAO_ADDRESS] });
  const { writeContractAsync: writeDAO } = useScaffoldWriteContract("CLAWDDAO");
  const { writeContractAsync: writeClawd } = useScaffoldWriteContract("CLAWD");
  const { data: propEvents } = useScaffoldEventHistory({ contractName: "CLAWDDAO", eventName: "ProposalCreated", fromBlock: 0n, watch: true });
  const needsApproval = !allowance || allowance < parseUnits("100000", 18);

  const proposals = (propEvents || []).map(e => ({
    id: Number((e.args as any).id || 0), proposer: (e.args as any).proposer,
    title: (e.args as any).title || "", deadline: Number((e.args as any).deadline || 0),
  })).reverse();

  return (
    <div className="flex flex-col items-center grow pt-6 px-4 pb-12">
      <div className="w-full max-w-xl">
        <div className="text-center mb-8">
          <h1 className="text-5xl mb-4">🏛️</h1>
          <h2 className="text-3xl font-bold mb-2">CLAWD DAO</h2>
          <p className="opacity-60">Governance. Propose (1K CLAWD) + Vote (100 CLAWD). All burned.</p>
        </div>
        <div className="grid grid-cols-2 gap-3 mb-6">
          <div className="bg-base-200 rounded-xl p-3 text-center"><p className="text-xl font-bold">{totalVotes?.toString() || "0"}</p><p className="text-xs opacity-60">Total Votes</p></div>
          <div className="bg-base-200 rounded-xl p-3 text-center"><p className="text-xl font-bold text-error">{formatClawd(totalBurned)}</p><p className="text-xs opacity-60">Burned 🔥</p></div>
        </div>
        {address && needsApproval && <button className="btn btn-warning w-full mb-6" onClick={async () => { try { await writeClawd({ functionName: "approve", args: [DAO_ADDRESS, parseUnits("999999999", 18)] }); } catch {} }}>Approve</button>}
        {proposals.length === 0 ? (
          <div className="bg-base-200 rounded-2xl p-12 text-center opacity-40"><p className="text-4xl mb-2">🏛️</p><p>No proposals yet.</p></div>
        ) : (
          <div className="space-y-3">{proposals.map(p => (
            <div key={p.id} className="bg-base-200 rounded-xl p-4">
              <p className="font-bold mb-1">#{p.id}: {p.title}</p>
              <div className="flex justify-between items-center mb-2"><Address address={p.proposer} /></div>
              {address && !needsApproval && (
                <div className="flex gap-2">
                  <button className="btn btn-success btn-sm flex-1" onClick={async () => { try { await writeDAO({ functionName: "vote", args: [BigInt(p.id), true] }); } catch {} }}>👍 For</button>
                  <button className="btn btn-error btn-sm flex-1" onClick={async () => { try { await writeDAO({ functionName: "vote", args: [BigInt(p.id), false] }); } catch {} }}>👎 Against</button>
                </div>
              )}
            </div>
          ))}</div>
        )}
      </div>
    </div>
  );
};
export default Home;
