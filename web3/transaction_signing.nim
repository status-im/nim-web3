# nim-web3
# Copyright (c) 2019-2025 Status Research & Development GmbH
# Licensed under either of
#  * Apache License, version 2.0, ([LICENSE-APACHE](LICENSE-APACHE))
#  * MIT license ([LICENSE-MIT](LICENSE-MIT))
# at your option.
# This file may not be copied, modified, or distributed except according to
# those terms.

import
  ./[eth_api_types, transactions_conv],
  eth/common/[keys, transactions_rlp, transaction_utils]

func encodeTransaction*(s: TransactionArgs, pk: PrivateKey, txType: TxType): seq[byte] =
  case txType
  of TxLegacy:
    var tr = to(s, Transaction)
    tr.txType = TxLegacy
    tr.signature = tr.sign(pk, s.chainId.isSome)
    RlpBuf.encode(tr)
  of TxEip2930, TxEip1559, TxEip4844, TxEip7702:
    var tr = to(s, Transaction)
    tr.txType = txType
    tr.signature = tr.sign(pk, true)
    RlpBuf.encode(tr)
  of TxType5, TxEip8141:
    # Frame Transaction is not using traditional signing mechanism
    raiseAssert "Unsupported transaction type"

func encodeTransaction*(s: TransactionArgs, pk: PrivateKey): seq[byte] =
  encodeTransaction(s, pk, txType(s))

func encodeTransaction*(
    s: TransactionArgs, pk: PrivateKey, chainId: ChainId
): seq[byte] {.deprecated: "Provide chainId in TransactionArgs".} =
  var tr = to(s, Transaction)
  tr.txType = TxLegacy
  tr.chainId = chainId
  tr.signature = tr.sign(pk, true)
  RlpBuf.encode(tr)
