/// 计算分组汇总 - 极速版

priv struct GroupData {
  dims : FixedArray[Int]
  sums : FixedArray[Double]
}

let buffer : Ref[FixedArray[Double]] = Ref(FixedArray::make(1, 0.0))

pub fn init_buffer(size : Int) -> Unit {
  buffer.val = FixedArray::make(size, 0.0)
}

pub fn set_f64(index : Int, value : Double) -> Unit {
  buffer.val[index] = value
}

pub fn get_f64(index : Int) -> Double {
  buffer.val[index]
}

pub fn group_and_sum_memory() -> Int {
  let buf = buffer.val
  let num_rows = buf[0].to_int()
  let num_dims = buf[1].to_int()
  let num_sums = buf[2].to_int()
  let row_size = num_dims + num_sums

  let groups : @hashmap.HashMap[String, GroupData] = @hashmap.HashMap([], capacity=64)

  for i in 0..<num_rows {
    let offset = 3 + i * row_size
    
    let key_parts : Array[String] = []
    let dims_arr = FixedArray::make(num_dims, 0)
    for d in 0..<num_dims {
      let dim_id = buf[offset + d].to_int()
      dims_arr[d] = dim_id
      key_parts.push(dim_id.to_string())
    }
    let key = key_parts.join("_")

    let group_data = match groups.get(key) {
      Some(data) => data
      None => {
        let data = GroupData::{ dims: dims_arr, sums: FixedArray::make(num_sums, 0.0) }
        groups.set(key, data)
        data
      }
    }

    for s in 0..<num_sums {
      let val = buf[offset + num_dims + s]
      group_data.sums[s] = group_data.sums[s] + val
    }
  }

  let result_row_count = groups.length()
  buf[0] = result_row_count.to_double()
  buf[1] = num_dims.to_double()
  buf[2] = num_sums.to_double()

  let out_idx = Ref(3)
  groups.each(fn(_, group_data) {
    for d in 0..<num_dims {
      buf[out_idx.val] = group_data.dims[d].to_double()
      out_idx.val = out_idx.val + 1
    }
    for s in 0..<num_sums {
      buf[out_idx.val] = group_data.sums[s]
      out_idx.val = out_idx.val + 1
    }
  })

  out_idx.val
}
