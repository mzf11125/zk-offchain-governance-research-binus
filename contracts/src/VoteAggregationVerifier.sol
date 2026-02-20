// SPDX-License-Identifier: GPL-3.0
/*
    Copyright 2021 0KIMS association.

    This file is generated with [snarkJS](https://github.com/iden3/snarkjs).

    snarkJS is a free software: you can redistribute it and/or modify it
    under the terms of the GNU General Public License as published by
    the Free Software Foundation, either version 3 of the License, or
    (at your option) any later version.

    snarkJS is distributed in the hope that it will be useful, but WITHOUT
    ANY WARRANTY; without even the implied warranty of MERCHANTABILITY
    or FITNESS FOR A PARTICULAR PURPOSE. See the GNU General Public
    License for more details.

    You should have received a copy of the GNU General Public License
    along with snarkJS. If not, see <https://www.gnu.org/licenses/>.
*/

pragma solidity >=0.7.0 <0.9.0;

contract Groth16Verifier {
    // Scalar field size
    uint256 constant r    = 21888242871839275222246405745257275088548364400416034343698204186575808495617;
    // Base field size
    uint256 constant q   = 21888242871839275222246405745257275088696311157297823662689037894645226208583;

    // Verification Key data
    uint256 constant alphax  = 4369814933516330971122202383671136157994438053612810367264278945529294065045;
    uint256 constant alphay  = 13182316923916431186917067905638404026408807772474214239460891075887712255292;
    uint256 constant betax1  = 11992661682669371444321696217135558200751695921264296217133938192677211213872;
    uint256 constant betax2  = 6476882290641478026197918951422359028920161146325944954977624642217579231412;
    uint256 constant betay1  = 15500590395573600129277226177192946651532334380407186284747154793235636978449;
    uint256 constant betay2  = 16895485685930756013349530938304906556206044181531939456490925791179365903229;
    uint256 constant gammax1 = 11559732032986387107991004021392285783925812861821192530917403151452391805634;
    uint256 constant gammax2 = 10857046999023057135944570762232829481370756359578518086990519993285655852781;
    uint256 constant gammay1 = 4082367875863433681332203403145435568316851327593401208105741076214120093531;
    uint256 constant gammay2 = 8495653923123431417604973247489272438418190587263600148770280649306958101930;
    uint256 constant deltax1 = 15462632104890355602978286212249787099294566760136773299594432772886799881464;
    uint256 constant deltax2 = 12206204930672861003992666852420213216729893715233814525398310879972191265539;
    uint256 constant deltay1 = 6146130541995491323181255397880918657160607332844982030689910698885468400923;
    uint256 constant deltay2 = 16235847272891710421972450645725858490823123226533323092345033972167686786117;

    
    uint256 constant IC0x = 1696110327065699400679672856141933876848752301956344314345812551657753337006;
    uint256 constant IC0y = 12516069549082108920593980168898040995816122914969439601108960962655016787536;
    
    uint256 constant IC1x = 19158459272170983026486053121930225729632811649014668852098764596044606033449;
    uint256 constant IC1y = 965765864967344863207053840903261442982103005353097624197867159691465537693;
    
    uint256 constant IC2x = 7494453252576682039521879261263292275169882560361296048595153078340481675112;
    uint256 constant IC2y = 11793771966771958595015287447251929192649615555969124485271079682245870086110;
    
    uint256 constant IC3x = 14149295531876499368633295744724625161772081882215359517179179088629679981674;
    uint256 constant IC3y = 4645992926015388540611527093110543133222040312097175123623697968904039514282;
    
    uint256 constant IC4x = 8947525915786414964181571898750878588258861253625687872335029839074911951357;
    uint256 constant IC4y = 16666880154602275472258503753279798205734266001092121108435502073873259306912;
    
    uint256 constant IC5x = 5885107923023978749409014994327151808711033680450927751339730225118938426811;
    uint256 constant IC5y = 20279920382851672919051701117681294298963627589641324382890079188508020922234;
    
    uint256 constant IC6x = 8810905275441152833507799154486997456401272691969057039925500609319618171328;
    uint256 constant IC6y = 1005285927010787335282962228707850465236423110617169542864265418777238441876;
    
    uint256 constant IC7x = 2643121114770415625809885764075504779792080379457761347703035506533673921926;
    uint256 constant IC7y = 18286763890248395876077694756050295624798965949921809777930289287410717746336;
    
    uint256 constant IC8x = 15563968508546346619320941155069168214439229599547584888150609070182618076108;
    uint256 constant IC8y = 6349234776327288803363478093577488874775440517862271985745530943126289201192;
    
    uint256 constant IC9x = 7620753598088573156678429640703412834089669238624296052580171455802497696849;
    uint256 constant IC9y = 12917094993716311052990574660805478278666661320756383605281674874336120381075;
    
    uint256 constant IC10x = 17989957742477251085527788836252309764398733222329090468775076013563255626493;
    uint256 constant IC10y = 7995778996258251712871903628961429902232242699111042241978787023152886546589;
    
 
    // Memory data
    uint16 constant pVk = 0;
    uint16 constant pPairing = 128;

    uint16 constant pLastMem = 896;

    function verifyProof(uint[2] calldata _pA, uint[2][2] calldata _pB, uint[2] calldata _pC, uint[10] calldata _pubSignals) public view returns (bool) {
        assembly {
            function checkField(v) {
                if iszero(lt(v, r)) {
                    mstore(0, 0)
                    return(0, 0x20)
                }
            }
            
            // G1 function to multiply a G1 value(x,y) to value in an address
            function g1_mulAccC(pR, x, y, s) {
                let success
                let mIn := mload(0x40)
                mstore(mIn, x)
                mstore(add(mIn, 32), y)
                mstore(add(mIn, 64), s)

                success := staticcall(sub(gas(), 2000), 7, mIn, 96, mIn, 64)

                if iszero(success) {
                    mstore(0, 0)
                    return(0, 0x20)
                }

                mstore(add(mIn, 64), mload(pR))
                mstore(add(mIn, 96), mload(add(pR, 32)))

                success := staticcall(sub(gas(), 2000), 6, mIn, 128, pR, 64)

                if iszero(success) {
                    mstore(0, 0)
                    return(0, 0x20)
                }
            }

            function checkPairing(pA, pB, pC, pubSignals, pMem) -> isOk {
                let _pPairing := add(pMem, pPairing)
                let _pVk := add(pMem, pVk)

                mstore(_pVk, IC0x)
                mstore(add(_pVk, 32), IC0y)

                // Compute the linear combination vk_x
                
                g1_mulAccC(_pVk, IC1x, IC1y, calldataload(add(pubSignals, 0)))
                
                g1_mulAccC(_pVk, IC2x, IC2y, calldataload(add(pubSignals, 32)))
                
                g1_mulAccC(_pVk, IC3x, IC3y, calldataload(add(pubSignals, 64)))
                
                g1_mulAccC(_pVk, IC4x, IC4y, calldataload(add(pubSignals, 96)))
                
                g1_mulAccC(_pVk, IC5x, IC5y, calldataload(add(pubSignals, 128)))
                
                g1_mulAccC(_pVk, IC6x, IC6y, calldataload(add(pubSignals, 160)))
                
                g1_mulAccC(_pVk, IC7x, IC7y, calldataload(add(pubSignals, 192)))
                
                g1_mulAccC(_pVk, IC8x, IC8y, calldataload(add(pubSignals, 224)))
                
                g1_mulAccC(_pVk, IC9x, IC9y, calldataload(add(pubSignals, 256)))
                
                g1_mulAccC(_pVk, IC10x, IC10y, calldataload(add(pubSignals, 288)))
                

                // -A
                mstore(_pPairing, calldataload(pA))
                mstore(add(_pPairing, 32), mod(sub(q, calldataload(add(pA, 32))), q))

                // B
                mstore(add(_pPairing, 64), calldataload(pB))
                mstore(add(_pPairing, 96), calldataload(add(pB, 32)))
                mstore(add(_pPairing, 128), calldataload(add(pB, 64)))
                mstore(add(_pPairing, 160), calldataload(add(pB, 96)))

                // alpha1
                mstore(add(_pPairing, 192), alphax)
                mstore(add(_pPairing, 224), alphay)

                // beta2
                mstore(add(_pPairing, 256), betax1)
                mstore(add(_pPairing, 288), betax2)
                mstore(add(_pPairing, 320), betay1)
                mstore(add(_pPairing, 352), betay2)

                // vk_x
                mstore(add(_pPairing, 384), mload(add(pMem, pVk)))
                mstore(add(_pPairing, 416), mload(add(pMem, add(pVk, 32))))


                // gamma2
                mstore(add(_pPairing, 448), gammax1)
                mstore(add(_pPairing, 480), gammax2)
                mstore(add(_pPairing, 512), gammay1)
                mstore(add(_pPairing, 544), gammay2)

                // C
                mstore(add(_pPairing, 576), calldataload(pC))
                mstore(add(_pPairing, 608), calldataload(add(pC, 32)))

                // delta2
                mstore(add(_pPairing, 640), deltax1)
                mstore(add(_pPairing, 672), deltax2)
                mstore(add(_pPairing, 704), deltay1)
                mstore(add(_pPairing, 736), deltay2)


                let success := staticcall(sub(gas(), 2000), 8, _pPairing, 768, _pPairing, 0x20)

                isOk := and(success, mload(_pPairing))
            }

            let pMem := mload(0x40)
            mstore(0x40, add(pMem, pLastMem))

            // Validate that all evaluations ∈ F
            
            checkField(calldataload(add(_pubSignals, 0)))
            
            checkField(calldataload(add(_pubSignals, 32)))
            
            checkField(calldataload(add(_pubSignals, 64)))
            
            checkField(calldataload(add(_pubSignals, 96)))
            
            checkField(calldataload(add(_pubSignals, 128)))
            
            checkField(calldataload(add(_pubSignals, 160)))
            
            checkField(calldataload(add(_pubSignals, 192)))
            
            checkField(calldataload(add(_pubSignals, 224)))
            
            checkField(calldataload(add(_pubSignals, 256)))
            
            checkField(calldataload(add(_pubSignals, 288)))
            

            // Validate all evaluations
            let isValid := checkPairing(_pA, _pB, _pC, _pubSignals, pMem)

            mstore(0, isValid)
             return(0, 0x20)
         }
     }
 }
