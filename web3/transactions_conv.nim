# nim-web3
# Copyright (c) 2026 Status Research & Development GmbH
# Licensed under either of
#  * Apache License, version 2.0, ([LICENSE-APACHE](LICENSE-APACHE))
#  * MIT license ([LICENSE-MIT](LICENSE-MIT))
# at your option.
# This file may not be copied, modified, or distributed except according to
# those terms.

{.push raises: [], gcsafe.}

import std/sequtils, results, web3/eth_api_types, eth/common/eth_types_rlp

export sequtils, results, eth_api_types

func txType*(args: TransactionArgs): TxType =
  ## Infer the transaction type from the fields present in `args`.
  ## Precedence (highest first): frames, authorization list, blob hashes,
  ## 1559 fee fields, access list, otherwise legacy.
  if args.frames.isSome:
    TxEip8141
  elif args.authorizationList.isSome:
    TxEip7702
  elif args.blobVersionedHashes.isSome:
    TxEip4844
  elif args.maxFeePerGas.isSome or args.maxPriorityFeePerGas.isSome:
    TxEip1559
  elif args.accessList.isSome:
    TxEip2930
  else:
    TxLegacy

func to*(v: TransactionFrameObject, _: type TransactionFrame): TransactionFrame =
  ## `mode` and `flags` must fit in a byte.
  TransactionFrame(
    mode: uint8(v.mode),
    flags: uint8(v.flags),
    target: v.target,
    gasLimit: GasInt(v.executionGas),
    stateGasLimit: GasInt(v.stateGas),
    value: v.value,
    data: v.data,
  )

func to*(v: TransactionObject, _: type Transaction): Transaction =
  ## Canonical `TransactionObject` -> nim-eth `Transaction` conversion.
  ##
  ## Pure field mapping used to reconstruct a `Transaction` from a JSON-RPC
  ## transaction object. Validation remains the responsibility of the caller.
  Transaction(
    txType: v.`type`.get(0.Quantity).TxType,
    chainId: v.chainId.get(0.u256),
    nonce: v.nonce.AccountNonce,
    gasPrice: v.gasPrice,
    maxPriorityFeePerGas: v.maxPriorityFeePerGas.get(0.u256),
    maxFeePerGas: v.maxFeePerGas.get(v.maxFee.get(0.u256)),
    gasLimit: v.gas.GasInt,
    to: v.to,
    value: v.value,
    payload: v.input,
    accessList: v.accessList.get(@[]),
    maxFeePerBlobGas: v.maxFeePerBlobGas.get(0.u256),
    versionedHashes: v.blobVersionedHashes.get(@[]),
    V: v.v.uint64,
    R: v.r,
    S: v.s,
    authorizationList: v.authorizationList.get(@[]),
    sender: v.`from`,
    frames: v.frames.get(@[]).mapIt(it.to(TransactionFrame)),
    nonceKeys: v.nonceKeys.get(@[]),
  )

func to*(v: TransactionArgs, _: type Transaction): Transaction =
  ## Canonical `TransactionArgs` -> nim-eth `Transaction` conversion.
  ##
  ## Pure field mapping - validation remains the responsibility of the caller.
  Transaction(
    txType: txType(v),
    chainId: v.chainId.get(0.u256),
    nonce: v.nonce.get(0.Quantity).AccountNonce,
    gasPrice: v.gasPrice.get(0.u256),
    maxPriorityFeePerGas: v.maxPriorityFeePerGas.get(0.u256),
    maxFeePerGas:
      if v.frames.isSome:
        v.maxFee.get(0.u256)
      else:
        v.maxFeePerGas.get(0.u256),
    gasLimit: v.gas.get(0.Quantity).GasInt,
    to: v.to,
    value: v.value.get(0.u256),
    payload: v.payload(),
    accessList: v.accessList.get(@[]),
    maxFeePerBlobGas: v.maxFeePerBlobGas.get(0.u256),
    versionedHashes: v.blobVersionedHashes.get(@[]),
    authorizationList: v.authorizationList.get(@[]),
    sender: v.source.get(default(Address)),
    frames:
      if v.frames.isSome():
        v.frames[].mapIt(it.to(TransactionFrame))
      else:
        @[],
    nonceKeys: v.nonceKeys.get(@[]),
  )
